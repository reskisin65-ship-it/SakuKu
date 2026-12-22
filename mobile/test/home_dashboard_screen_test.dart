import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sakuku/core/theme/app_theme.dart';
import 'package:sakuku/features/home/data/home_controller.dart';
import 'package:sakuku/features/home/data/home_models.dart';
import 'package:sakuku/features/home/data/home_repository.dart';
import 'package:sakuku/features/home/presentation/home_dashboard_screen.dart';

void main() {
  testWidgets('home shows a retry state when no summary data is available', (
    tester,
  ) async {
    final controller = _IdleHomeController();

    await tester.pumpWidget(
      ChangeNotifierProvider<HomeController>.value(
        value: controller,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const HomeDashboardScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ringkasan belum tersedia.'), findsOneWidget);
    expect(find.text('Muat ulang'), findsOneWidget);
  });
}

class _IdleHomeController extends HomeController {
  _IdleHomeController() : super(repository: _UnusedHomeRepository());

  @override
  Future<void> load(int month, int year) async {}
}

class _UnusedHomeRepository implements HomeRepository {
  @override
  Future<HomeModel> load(int month, int year) {
    throw UnimplementedError();
  }
}
