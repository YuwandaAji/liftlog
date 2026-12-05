<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutPlan;
use App\Models\WorkoutSession;
use App\Services\ProgressionService;
use Illuminate\Http\Request;

class ProgressionController extends Controller
{
    /** Saran progresi per plan item. Hanya membaca data; tidak mengubah rencana atau hasil kamera. */
    public function show(Request $request, WorkoutPlan $workoutPlan, ProgressionService $progression)
    {
        $userId = $request->user()->id;
        abort_unless($workoutPlan->user_id === $userId, 404);

        $items = $workoutPlan->items()
            ->with('exercise:id,name,type,kind')
            ->orderBy('day_number')
            ->orderBy('position')
            ->get();

        $dayByWeekday = $workoutPlan->schedules()->pluck('day_number', 'weekday');
        $exerciseIds = $items->pluck('exercise_id')->unique()->all();

        // Hanya sesi selesai milik user pada rencana ini (latihan bebas tidak ikut).
        $sessions = WorkoutSession::query()
            ->where('user_id', $userId)
            ->where('workout_plan_id', $workoutPlan->id)
            ->whereNotNull('ended_at')
            ->with(['sets' => fn ($q) => $q->whereIn('exercise_id', $exerciseIds)->orderBy('set_number')])
            ->orderByDesc('started_at')
            ->limit(ProgressionService::SESSION_LOOKBACK)
            ->get();

        // Hari rencana sebuah sesi mengikuti jadwal pada hari sesi dimulai (sama seperti SessionSummaryService).
        $rows = $sessions->map(function ($s) use ($dayByWeekday) {
            $day = $dayByWeekday->get($s->started_at->dayOfWeekIso);

            return [
                'day_number' => $day === null ? null : (int) $day,
                'sets' => $s->sets->map(fn ($set) => [
                    'exercise_id' => (int) $set->exercise_id,
                    'valid_reps' => (int) $set->valid_reps,
                    'total_reps' => (int) $set->total_reps,
                    'weight_kg' => $set->weight_kg,
                ])->all(),
            ];
        })->all();

        $result = $items->map(function ($item) use ($rows, $progression) {
            $forItem = [];
            foreach ($rows as $row) {
                if ($row['day_number'] !== (int) $item->day_number) {
                    continue;
                }
                $sets = array_values(array_filter(
                    $row['sets'],
                    fn ($set) => $set['exercise_id'] === (int) $item->exercise_id
                ));
                if ($sets) {
                    $forItem[] = ['sets' => $sets];
                }
            }

            return $progression->decide([
                'plan_item_id' => $item->id,
                'exercise_id' => (int) $item->exercise_id,
                'exercise_name' => $item->exercise->name,
                'day_number' => (int) $item->day_number,
                'type' => $item->exercise->type,
                'kind' => $item->exercise->kind,
                'weight_kg' => $item->weight_kg,
                'target_reps' => $item->target_reps,
                'target_sets' => $item->target_sets,
            ], $forItem);
        })->filter()->values();

        return response()->json($result);
    }
}