<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutSession;
use App\Models\WorkoutSet;
use Illuminate\Http\Request;

class HistoryController extends Controller
{
    /** Data tab Grafik: tren skor form dan distribusi set per kelompok otot (30 hari). */
    public function charts(Request $request)
    {
        $userId = $request->user()->id;
        $from = now()->subDays(29)->startOfDay();

        $sessions = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->where('started_at', '>=', $from)
            ->with(['plan:id,name', 'sets.exercise:id,name'])
            ->orderBy('started_at')
            ->get();

        $trend = [];
        $valid = 0;
        $total = 0;
        foreach ($sessions as $session) {
            $v = (int) $session->sets->sum('valid_reps');
            $t = (int) $session->sets->sum('total_reps');
            $valid += $v;
            $total += $t;
            if ($t > 0) {
                $trend[] = [
                    'session_id' => $session->id,
                    'date' => $session->started_at->toDateString(),
                    'title' => $this->title($session),
                    'valid_reps' => $v,
                    'total_reps' => $t,
                    'form_score' => round($v / $t, 3),
                ];
            }
        }

        $rows = WorkoutSet::query()
            ->join('workout_sessions', 'workout_sessions.id', '=', 'workout_sets.workout_session_id')
            ->join('exercises', 'exercises.id', '=', 'workout_sets.exercise_id')
            ->where('workout_sessions.user_id', $userId)
            ->whereNotNull('workout_sessions.ended_at')
            ->where('workout_sessions.started_at', '>=', $from)
            ->selectRaw('exercises.target_muscle as muscle, COUNT(*) as set_count')
            ->groupBy('exercises.target_muscle')
            ->get();

        $sum = (int) $rows->sum('set_count');
        $muscles = $rows->map(fn ($r) => [
            'label' => collect(explode(',', (string) $r->muscle))
                ->map(fn ($m) => trim($m))->filter()->implode(' & '),
            'sets' => (int) $r->set_count,
            'percent' => $sum > 0 ? (int) round(100 * $r->set_count / $sum) : 0,
        ])->sortByDesc('sets')->values()->take(5)->all();

        return response()->json([
            'days' => 30,
            'form_avg' => $total > 0 ? round($valid / $total, 3) : null,
            'form_trend' => $trend,
            'muscles' => $muscles,
        ]);
    }

    private function title(WorkoutSession $session): string
    {
        if ($session->plan) {
            return $session->plan->name;
        }

        $names = $session->sets->pluck('exercise.name')->filter()->unique()->values();

        return $names->count() === 1 ? $names->first() : 'Latihan bebas';
    }
}