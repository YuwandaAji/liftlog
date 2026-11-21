<?php

namespace App\Services;

use App\Models\WorkoutSession;

class SessionSummaryService
{
    public function __construct(private PersonalRecordService $records) {}

    public function build(WorkoutSession $session): array
    {
        $session->loadMissing(['plan:id,name', 'sets.exercise:id,name,type,kind,camera_position']);

        $sets = $session->sets->sortBy('id')->values();
        $valid = (int) $sets->sum('valid_reps');
        $total = (int) $sets->sum('total_reps');
        $rests = $sets->pluck('actual_rest_seconds')->filter(fn ($v) => $v !== null);

        [$dayNumber, $items] = $this->planDay($session);
        $itemsByExercise = $items->keyBy('exercise_id');

        $exercises = $sets->groupBy('exercise_id')->map(function ($group) use ($itemsByExercise) {
            $exercise = $group->first()->exercise;
            $item = $itemsByExercise->get($exercise->id);
            $v = (int) $group->sum('valid_reps');
            $t = (int) $group->sum('total_reps');

            return [
                'exercise_id' => $exercise->id,
                'name' => $exercise->name,
                'type' => $exercise->type,
                'kind' => $exercise->kind,
                'camera_position' => $exercise->camera_position,
                'sets_count' => $group->count(),
                'valid_reps' => $v,
                'total_reps' => $t,
                'duration_seconds' => $exercise->kind === 'duration'
                    ? (int) $group->sum('duration_seconds')
                    : null,
                'form_score' => $t > 0 ? round($v / $t, 3) : null,
                'target_sets' => $item?->target_sets,
                'complete' => $item ? $group->count() >= $item->target_sets : null,
            ];
        })->values();

        // Persentase target: hanya gerakan berbasis rep pada rencana hari itu.
        $target = 0;
        $achieved = 0;
        foreach ($items as $item) {
            if ($item->target_reps === null) {
                continue;
            }
            $target += $item->target_sets * $item->target_reps;
            $achieved += $sets->where('exercise_id', $item->exercise_id)
                ->sortBy('set_number')
                ->take($item->target_sets)
                ->sum(fn ($s) => min($s->valid_reps, $item->target_reps));
        }

        return [
            'sets_count' => $sets->count(),
            'valid_reps' => $valid,
            'total_reps' => $total,
            'form_score' => $total > 0 ? round($valid / $total, 3) : null,
            'duration_seconds' => $session->ended_at
                ? (int) $session->started_at->diffInSeconds($session->ended_at)
                : null,
            'volume_kg' => round($sets->sum(fn ($s) => ($s->weight_kg ?? 0) * $s->valid_reps), 1),
            'avg_rest_seconds' => $rests->isEmpty() ? null : (int) round($rests->avg()),
            'day_number' => $dayNumber,
            'target_percent' => $target > 0 ? (int) round(100 * $achieved / $target) : null,
            'exercises_planned' => $items->isEmpty() ? null : $items->count(),
            'exercises_complete' => $exercises->where('complete', true)->count(),
            'exercises' => $exercises->all(),
            'records' => $this->records->forSession($session),
        ];
    }

    /** [nomor hari rencana, item rencana hari itu] menurut jadwal pada hari sesi dimulai. */
    private function planDay(WorkoutSession $session): array
    {
        $plan = $session->plan;
        if (! $plan) {
            return [null, collect()];
        }

        $row = $plan->schedules()->where('weekday', $session->started_at->dayOfWeekIso)->first();
        if (! $row) {
            return [null, collect()];
        }

        return [(int) $row->day_number, $plan->items()->where('day_number', $row->day_number)->get()];
    }
}