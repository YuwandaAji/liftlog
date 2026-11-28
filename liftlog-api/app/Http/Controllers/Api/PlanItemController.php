<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Exercise;
use App\Models\WorkoutPlan;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class PlanItemController extends Controller
{
    private const REST = ['bodyweight' => 60, 'dumbbell' => 90];

    private const RULES = [
        'target_sets' => 'nullable|integer|between:1,10',
        'target_reps' => 'nullable|integer|between:1,100',
        'target_duration_seconds' => 'nullable|integer|between:5,600',
        'weight_kg' => 'nullable|numeric|between:0,500',
        'rest_seconds' => 'nullable|integer|between:10,600',
        'rest_after_seconds' => 'nullable|integer|between:10,600',
    ];

    public function store(Request $request, WorkoutPlan $workoutPlan)
    {
        abort_unless($workoutPlan->user_id === $request->user()->id, 404);

        $data = $request->validate(self::RULES + [
            'exercise_id' => 'required|integer|exists:exercises,id',
            'day_number' => 'required|integer|between:1,'.$workoutPlan->days_per_week,
        ]);

        $exercise = Exercise::findOrFail($data['exercise_id']);
        $duration = $exercise->kind === 'duration';

        $position = (int) $workoutPlan->items()->where('day_number', $data['day_number'])->max('position') + 1;

        $item = $workoutPlan->items()->create([
            'exercise_id' => $exercise->id,
            'day_number' => $data['day_number'],
            'position' => $position,
            'target_sets' => $data['target_sets'] ?? 3,
            'target_reps' => $duration ? null : ($data['target_reps'] ?? 10),
            'target_duration_seconds' => $duration ? ($data['target_duration_seconds'] ?? 30) : null,
            'weight_kg' => $exercise->type === 'dumbbell' ? ($data['weight_kg'] ?? null) : null,
            'rest_seconds' => $data['rest_seconds'] ?? (self::REST[$exercise->type] ?? 60),
            'rest_after_seconds' => $data['rest_after_seconds'] ?? null,
        ]);

        return response()->json($item->load('exercise'), 201);
    }

    public function update(Request $request, int $id)
    {
        $item = $this->findOwned($request, $id);
        $exercise = $item->exercise;
        $data = $request->validate(self::RULES);

        $payload = [];
        if (! empty($data['target_sets'])) {
            $payload['target_sets'] = $data['target_sets'];
        }
        if (! empty($data['rest_seconds'])) {
            $payload['rest_seconds'] = $data['rest_seconds'];
        }
        if (! empty($data['rest_after_seconds'])) {
            $payload['rest_after_seconds'] = $data['rest_after_seconds'];
        }
        if ($exercise->kind === 'reps' && ! empty($data['target_reps'])) {
            $payload['target_reps'] = $data['target_reps'];
        }
        if ($exercise->kind === 'duration' && ! empty($data['target_duration_seconds'])) {
            $payload['target_duration_seconds'] = $data['target_duration_seconds'];
        }
        // Beban hanya untuk dumbbell (bodyweight terkunci).
        if ($exercise->type === 'dumbbell' && array_key_exists('weight_kg', $data)) {
            $payload['weight_kg'] = $data['weight_kg'];
        }

        $item->update($payload);

        return response()->json($item->refresh()->load('exercise'));
    }

    public function destroy(Request $request, int $id)
    {
        $item = $this->findOwned($request, $id);

        $siblings = $item::query()
            ->where('workout_plan_id', $item->workout_plan_id)
            ->where('day_number', $item->day_number);

        if ($siblings->count() <= 1) {
            return response()->json(['message' => 'Setiap hari minimal punya satu gerakan.'], 422);
        }

        $item->delete();

        // Rapikan urutan agar tetap 1..n
        $item::query()
            ->where('workout_plan_id', $item->workout_plan_id)
            ->where('day_number', $item->day_number)
            ->orderBy('position')
            ->get()
            ->each(fn ($it, $i) => $it->update(['position' => $i + 1]));

        return response()->noContent();
    }

    /** Mengatur ulang urutan gerakan satu hari. Body: item_ids = semua id item hari itu, urut baru. */
    public function reorder(Request $request, WorkoutPlan $workoutPlan, int $day)
    {
        abort_unless($workoutPlan->user_id === $request->user()->id, 404);

        $data = $request->validate([
            'item_ids' => 'required|array|min:1',
            'item_ids.*' => 'integer|distinct',
        ]);

        $items = $workoutPlan->items()->where('day_number', $day)->get();
        $ids = collect($data['item_ids'])->map(fn ($i) => (int) $i);

        if ($items->count() !== $ids->count() || $items->pluck('id')->diff($ids)->isNotEmpty()) {
            return response()->json(['message' => 'Daftar gerakan tidak cocok dengan hari ini.'], 422);
        }

        DB::transaction(function () use ($items, $ids) {
            // Dua tahap agar aman bila ada indeks unik (rencana, hari, posisi).
            foreach ($ids as $i => $id) {
                $items->firstWhere('id', $id)->update(['position' => 100 + $i]);
            }
            foreach ($ids as $i => $id) {
                $items->firstWhere('id', $id)->update(['position' => $i + 1]);
            }
        });

        return response()->json(
            $workoutPlan->items()->where('day_number', $day)->orderBy('position')->with('exercise')->get()
        );
    }

    private function findOwned(Request $request, int $id)
    {
        $related = (new WorkoutPlan)->items()->getRelated();

        return $related::query()
            ->whereIn('workout_plan_id', WorkoutPlan::where('user_id', $request->user()->id)->select('id'))
            ->with('exercise')
            ->findOrFail($id);
    }
}