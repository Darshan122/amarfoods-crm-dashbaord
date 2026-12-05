import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/buyer_provider.dart';
import 'views/dashboard_view.dart';

import 'services/template_service.dart';

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  runApp(const BuyerCRMApp());
}

class BuyerCRMApp extends StatefulWidget {
  const BuyerCRMApp({super.key});

  @override
  State<BuyerCRMApp> createState() => _BuyerCRMAppState();
}

class _BuyerCRMAppState extends State<BuyerCRMApp> {
  late final BuyerProvider _buyerProvider;

  @override
  void initState() {
    super.initState();
    _buyerProvider = BuyerProvider();
    TemplateService().init();
  }

  @override
  void dispose() {
    _buyerProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _buyerProvider,
      builder: (context, _) {
        return MaterialApp(
          title: 'Amar Foods - B2B Sales & Importer CRM',
          debugShowCheckedModeBanner: false,
          scrollBehavior: AppScrollBehavior(),
          theme: ThemeData.light().copyWith(
            scaffoldBackgroundColor: const Color(0xFFF4F7FB),
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0F294A), // Navy Blue foundation
              secondary: Color(0xFF059669), // Green Domestic accent
              tertiary: Color(0xFF2563EB), // Blue International accent
              surface: Colors.white,
            ),
            textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme),
          ),
          home: DashboardView(provider: _buyerProvider),
        );
      },
    );
  }
}
