<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutPlan;
use App\Models\WorkoutSession;
use App\Services\StreakService;
use Illuminate\Http\Request;

class ProfileOverviewController extends Controller
{
    public function show(Request $request, StreakService $streaks)
    {
        $user = $request->user();

        $plan = WorkoutPlan::where('user_id', $user->id)->where('is_active', true)->latest('id')->first();
        $scheduled = $plan ? $plan->schedules()->pluck('weekday')->map(fn ($d) => (int) $d)->all() : [];

        $last = WorkoutSession::where('user_id', $user->id)
            ->whereNotNull('ended_at')
            ->with(['plan:id,name', 'sets.exercise:id,name'])
            ->latest('started_at')
            ->first();

        return response()->json([
            'name' => $user->name,
            'joined_at' => $user->created_at,
            'streak_days' => $streaks->current($user->id, $scheduled),
            'best_streak_days' => $streaks->best($user->id, $scheduled),
            'last_session' => $last ? $this->lastSession($last) : null,
        ]);
    }

    private function lastSession(WorkoutSession $s): array
    {
        $valid = (int) $s->sets->sum('valid_reps');
        $total = (int) $s->sets->sum('total_reps');

        if ($s->plan) {
            $title = $s->plan->name;
        } else {
            $names = $s->sets->pluck('exercise.name')->filter()->unique()->values();
            $title = $names->count() === 1 ? $names->first() : 'Latihan bebas';
        }

        return [
            'id' => $s->id,
            'started_at' => $s->started_at,
            'title' => $title,
            'valid_reps' => $valid,
            'form_score' => $total > 0 ? round($valid / $total, 3) : null,
            'duration_seconds' => (int) $s->started_at->diffInSeconds($s->ended_at),
            'volume_kg' => round($s->sets->sum(fn ($set) => ($set->weight_kg ?? 0) * $set->valid_reps), 1),
        ];
    }
}