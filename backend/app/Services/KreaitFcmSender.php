<?php

namespace App\Services;

use App\Contracts\FcmSender;
use Kreait\Firebase\Contract\Messaging;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;

final readonly class KreaitFcmSender implements FcmSender
{
    public function __construct(private Messaging $messaging) {}

    public function send(
        array $tokens,
        string $title,
        string $body,
        array $data,
    ): FcmSendResult {
        $message = CloudMessage::new()
            ->withNotification(Notification::create($title, $body))
            ->withData($data);

        $report = $this->messaging->sendMulticast($message, $tokens);

        return new FcmSendResult(
            $report->successes()->count(),
            $report->unknownTokens(),
        );
    }
}
