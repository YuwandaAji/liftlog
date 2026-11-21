<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutPlan;
use App\Models\WorkoutSession;
use Carbon\Carbon;
use Illuminate\Http\Request;

class StatsController extends Controller
{
    public function weekly(Request $request)
    {
        $userId = $request->user()->id;

        $start = now()->startOfWeek();           // Senin
        $end = now()->endOfWeek();
        $prevStart = $start->copy()->subWeek();

        $thisWeek = $this->sessions($userId, $start, $end);
        $lastWeek = $this->sessions($userId, $prevStart, $start->copy()->subSecond());

        $valid = $this->sum($thisWeek, 'valid_reps');
        $total = $this->sum($thisWeek, 'total_reps');
        $prevValid = $this->sum($lastWeek, 'valid_reps');

        $plan = WorkoutPlan::where('user_id', $userId)
            ->where('is_active', true)
            ->latest('id')
            ->first();
        $scheduled = $plan
            ? $plan->schedules()->pluck('weekday')->map(fn ($d) => (int) $d)->all()
            : [];

        return response()->json([
            'sessions_done' => $thisWeek->count(),
            'sessions_target' => $plan?->days_per_week ?? count($scheduled),
            'valid_reps' => $valid,
            'valid_reps_delta' => $valid - $prevValid,
            'avg_form_score' => $total > 0 ? round($valid / $total, 3) : null,
            'streak_days' => $this->streak($userId, $scheduled),
            'done_weekdays' => $thisWeek
                ->map(fn ($s) => $s->started_at->dayOfWeekIso)
                ->unique()->sort()->values()->all(),
        ]);
    }

    private function sessions(int $userId, Carbon $from, Carbon $to)
    {
        return WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->whereBetween('started_at', [$from, $to])
            ->with('sets:id,workout_session_id,valid_reps,total_reps')
            ->get();
    }

    private function sum($sessions, string $column): int
    {
        return (int) $sessions->sum(fn ($s) => $s->sets->sum($column));
    }

    /**
     * Hari berturut-turut yang punya sesi selesai, dihitung mundur dari hari ini.
     * Hari istirahat (bukan hari jadwal) tidak memutus rantai; hari jadwal yang
     * terlewat memutusnya, kecuali hari ini (masih ada waktu). Tanpa rencana aktif,
     * setiap hari tanpa sesi memutus rantai.
     */
    private function streak(int $userId, array $scheduled): int
    {
        $done = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->where('started_at', '>=', now()->subDays(120)->startOfDay())
            ->pluck('started_at')
            ->map(fn ($d) => $d->toDateString())
            ->unique()
            ->flip();

        $streak = 0;
        for ($i = 0; $i < 120; $i++) {
            $day = now()->subDays($i);

            if ($done->has($day->toDateString())) {
                $streak++;
                continue;
            }

            $isScheduled = $scheduled === [] || in_array($day->dayOfWeekIso, $scheduled, true);
            if (! $isScheduled || $i === 0) {
                continue;
            }
            break;
        }

        return $streak;
    }
}