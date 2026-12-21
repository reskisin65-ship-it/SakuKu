enum NotificationDestination { budget, transactions }

NotificationDestination? notificationDestination(Map<String, dynamic> data) {
  final type = data['type'];
  final route = data['route'];

  if (type == 'budget_warning' || route == 'budget') {
    return NotificationDestination.budget;
  }
  if (type == 'daily_reminder' || route == 'transactions') {
    return NotificationDestination.transactions;
  }
  return null;
}
