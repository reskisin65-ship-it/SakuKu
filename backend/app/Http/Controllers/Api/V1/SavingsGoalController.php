<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SavingsGoalController extends Controller
{
    private function goals(Request $r) { return DB::table('savings_goals')->where('user_id', $r->user()->id); }
    private function ok($data = null) { return response()->json(['success' => true, 'message' => 'OK', 'data' => $data]); }
    public function index(Request $r) { return $this->ok(['goals' => $this->goals($r)->orderBy('target_date')->get()]); }
    public function store(Request $r) {
        $d = $r->validate(['name' => 'required|string|max:100', 'target_amount' => 'required|numeric|min:1|max:999999999999', 'target_date' => 'required|date|after_or_equal:today']);
        DB::table('savings_goals')->insert($d + ['user_id' => $r->user()->id, 'created_at' => now(), 'updated_at' => now()]);
        return $this->ok();
    }
    public function deposit(Request $r, int $id) {
        $d = $r->validate(['amount' => 'required|numeric|min:1|max:999999999999']);
        abort_unless($this->goals($r)->where('id', $id)->increment('saved_amount', $d['amount']), 404);
        return $this->ok();
    }
    public function destroy(Request $r, int $id) {
        abort_unless($this->goals($r)->where('id', $id)->delete(), 404);
        return $this->ok();
    }
}
