import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/repositories/player_progress_repository.dart';
import 'data/services/ad_service.dart';
import 'data/services/iap_service.dart';
import 'ui/core/garden_theme.dart';
import 'ui/features/garden/view_models/garden_app_view_model.dart';
import 'ui/features/garden/views/garden_home_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final progressRepo = PlayerProgressRepository();
  final adService = AdService();
  final iapService = IapService();
  final appViewModel = GardenAppViewModel(
    progressRepo: progressRepo,
    adService: adService,
    iapService: iapService,
  );
  await appViewModel.initialize();

  runApp(GardenBloomApp(viewModel: appViewModel));
}

class GardenBloomApp extends StatelessWidget {
  const GardenBloomApp({super.key, required this.viewModel});

  final GardenAppViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Garden Bloom',
      debugShowCheckedModeBanner: false,
      theme: GardenTheme.buildTheme(),
      home: GardenHomeView(viewModel: viewModel),
    );
  }
}
