<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\WorkoutSession;
use App\Models\WorkoutSet;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class WorkoutSetController extends Controller
{
    public function store(Request $request, int $id)
    {
        $data = $request->validate([
            'exercise_id' => ['required', 'integer', 'exists:exercises,id'],
            'valid_reps' => ['required', 'integer', 'min:0', 'max:1000'],
            'total_reps' => ['required', 'integer', 'min:0', 'max:1000', 'gte:valid_reps'],
            'duration_seconds' => ['nullable', 'integer', 'min:0', 'max:36000'],
            'weight_kg' => ['nullable', 'numeric', 'min:0', 'max:500'],
            'form_score' => ['nullable', 'numeric', 'between:0,1'],
            'actual_rest_seconds' => ['nullable', 'integer', 'min:0', 'max:3600'],
        ]);

        $set = DB::transaction(function () use ($request, $id, $data) {
            $session = WorkoutSession::where('user_id', $request->user()->id)
                ->lockForUpdate()
                ->findOrFail($id);

            abort_if($session->ended_at, 422, 'Sesi sudah selesai.');

            $number = (int) WorkoutSet::where('workout_session_id', $session->id)
                ->where('exercise_id', $data['exercise_id'])
                ->max('set_number') + 1;

            // form_score dihitung server dari rep (valid / total) agar data evaluasi bisa dipercaya
            $formScore = $data['total_reps'] > 0
                ? round($data['valid_reps'] / $data['total_reps'], 3)
                : ($data['form_score'] ?? null);

            return WorkoutSet::create([
                'workout_session_id' => $session->id,
                'exercise_id' => $data['exercise_id'],
                'set_number' => $number,
                'valid_reps' => $data['valid_reps'],
                'total_reps' => $data['total_reps'],
                'duration_seconds' => $data['duration_seconds'] ?? null,
                'weight_kg' => $data['weight_kg'] ?? null,
                'form_score' => $formScore,
                'actual_rest_seconds' => $data['actual_rest_seconds'] ?? null,
            ]);
        });

        return response()->json($set->load('exercise:id,name,type,kind'), 201);
    }

    // Hanya weight_kg yang boleh diubah; hasil kamera tidak bisa diedit.
    public function update(Request $request, int $id)
    {
        $data = $request->validate([
            'weight_kg' => ['nullable', 'numeric', 'min:0', 'max:500'],
        ]);

        $set = WorkoutSet::whereHas('session', fn ($q) => $q->where('user_id', $request->user()->id))
            ->findOrFail($id);

        $set->update(['weight_kg' => $data['weight_kg'] ?? null]);

        return response()->json($set);
    }
}