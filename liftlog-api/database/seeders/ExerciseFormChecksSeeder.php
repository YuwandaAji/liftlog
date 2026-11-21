<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class ExerciseFormChecksSeeder extends Seeder
{
    public function run(): void
    {
        $torso = [
            'id' => 'torso_lean', 'a' => 'shoulder', 'b' => 'hip', 'c' => 'knee',
            'min' => 35, 'max' => 180, 'cue' => 'Dada terlalu condong', 'min_frames' => 4,
        ];

        $armStraight = [
            'id' => 'arm_straight', 'a' => 'shoulder', 'b' => 'elbow', 'c' => 'wrist',
            'min' => 140, 'max' => 180, 'cue' => 'Jaga lengan tetap lurus', 'min_frames' => 4,
        ];

        $checks = [
            'Squat' => [$torso],
            'Dumbbell Squat' => [$torso],
            'Push-up' => [[
                'id' => 'body_line', 'a' => 'shoulder', 'b' => 'hip', 'c' => 'ankle',
                'min' => 155, 'max' => 180, 'cue' => 'Luruskan pinggul', 'min_frames' => 4,
            ]],
            'Zottman Curl' => [[
                'id' => 'elbow_flare', 'a' => 'elbow', 'b' => 'shoulder', 'c' => 'hip',
                'min' => 0, 'max' => 40, 'cue' => 'Rapatkan siku ke badan', 'min_frames' => 4,
            ]],
            'Dumbbell Lateral Raise' => [$armStraight],
            'Neutral Grip Front Raise' => [$armStraight, [
                'id' => 'torso_upright', 'a' => 'shoulder', 'b' => 'hip', 'c' => 'knee',
                'min' => 160, 'max' => 180, 'cue' => 'Jangan condong ke belakang', 'min_frames' => 4,
            ]],
        ];

        foreach ($checks as $name => $list) {
            DB::table('exercises')->where('name', $name)->update(['form_checks' => json_encode($list)]);
        }
    }
}