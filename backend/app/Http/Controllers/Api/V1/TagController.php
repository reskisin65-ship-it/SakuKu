<?php
namespace App\Http\Controllers\Api\V1;
use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class TagController extends Controller
{
    private function ok(array $data = []) { return response()->json(['success' => true, 'message' => 'OK', 'data' => $data]); }
    private function mine(Request $r) {
        return DB::table('transaction_tags as g')->join('transactions as t', 't.id', '=', 'g.transaction_id')->where('t.user_id', $r->user()->id);
    }
    public function index(Request $r) {
        return $this->ok(['rows' => $this->mine($r)->orderByDesc('t.transaction_date')->get(['g.name', 't.type', 't.amount', 't.transaction_date', 't.note'])]);
    }
    public function show(Request $r, int $id) {
        return $this->ok(['tags' => $this->mine($r)->where('t.id', $id)->pluck('g.name')]);
    }
    public function update(Request $r, int $id) {
        abort_unless(DB::table('transactions')->where('id', $id)->where('user_id', $r->user()->id)->exists(), 404);
        $d = $r->validate(['tags' => 'present|array|max:10', 'tags.*' => 'string|max:30']);
        $names = collect($d['tags'])->map(fn ($n) => mb_strtolower(trim($n)))->filter()->unique();
        DB::transaction(function () use ($id, $names) {
            DB::table('transaction_tags')->where('transaction_id', $id)->delete();
            DB::table('transaction_tags')->insert($names->map(fn ($n) => ['transaction_id' => $id, 'name' => $n])->values()->all());
        });
        return $this->ok();
    }
}
