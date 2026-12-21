<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\DB;
use RuntimeException;
use Tests\TestCase;

class HealthCheckTest extends TestCase
{
    public function test_health_check_reports_a_connected_database(): void
    {
        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Backend SakuKu berjalan.',
                'data' => [
                    'application' => 'SakuKu',
                    'status' => 'ok',
                    'database' => 'connected',
                ],
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'application',
                    'status',
                    'database',
                    'timestamp',
                ],
            ]);
    }

    public function test_health_check_reports_service_unavailable_when_database_fails(): void
    {
        DB::shouldReceive('select')
            ->once()
            ->andThrow(new RuntimeException('detail internal'));

        $response = $this->getJson('/api/v1/health');

        $response
            ->assertStatus(503)
            ->assertJson([
                'success' => false,
                'message' => 'Layanan backend tidak tersedia.',
            ]);

        $this->assertStringContainsString('"errors":{}', $response->getContent());
    }
}
