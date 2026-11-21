<?php

namespace App\Services;

use App\Models\WorkoutSession;
use App\Models\WorkoutSet;

class PersonalRecordService
{
    /**
     * Rekor yang dipecahkan di sesi ini, dibanding sesi-sesi selesai sebelumnya.
     * Dumbbell: beban tertinggi. Bodyweight: rep valid terbanyak dalam satu set.
     * Gerakan durasi (plank) belum dihitung. Gerakan yang belum punya riwayat
     * sebelumnya tidak dianggap rekor (belum ada pembanding).
     */
    public function forSession(WorkoutSession $session): array
    {
        $groups = $session->sets()
            ->with('exercise:id,name,type,kind')
            ->where('valid_reps', '>', 0)
            ->get()
            ->groupBy('exercise_id');

        $records = [];

        foreach ($groups as $exerciseId => $group) {
            $exercise = $group->first()->exercise;
            if (! $exercise || $exercise->kind === 'duration') {
                continue;
            }

            $weighted = $exercise->type === 'dumbbell';
            $column = $weighted ? 'weight_kg' : 'valid_reps';

            $current = $group->max($column);
            if ($current === null) {
                continue;
            }

            $previous = WorkoutSet::query()
                ->where('exercise_id', $exerciseId)
                ->where('valid_reps', '>', 0)
                ->whereHas('session', fn ($q) => $q
                    ->where('user_id', $session->user_id)
                    ->whereNotNull('ended_at')
                    ->where('started_at', '<', $session->started_at))
                ->max($column);

            if ($previous === null || (float) $current <= (float) $previous) {
                continue;
            }

            $delta = (float) $current - (float) $previous;

            $records[] = [
                'exercise_id' => (int) $exerciseId,
                'exercise_name' => $exercise->name,
                'metric' => $weighted ? 'weight' : 'reps',
                'value' => $weighted ? round((float) $current, 1) : (int) $current,
                'delta' => $weighted ? round($delta, 1) : (int) $delta,
            ];
        }

        return $records;
    }

    /** Rekor terbaru per gerakan (dari 20 sesi terakhir), terbaru lebih dulu. */
    public function latestForUser(int $userId, int $limit = 10): array
    {
        $sessions = WorkoutSession::where('user_id', $userId)
            ->whereNotNull('ended_at')
            ->orderByDesc('started_at')
            ->limit(20)
            ->get();

        $out = [];
        $seen = [];

        foreach ($sessions as $session) {
            foreach ($this->forSession($session) as $record) {
                if (isset($seen[$record['exercise_id']])) {
                    continue;
                }
                $seen[$record['exercise_id']] = true;
                $out[] = $record + ['achieved_at' => $session->ended_at];
            }
        }

        return array_slice($out, 0, $limit);
    }
}