import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/crop_provider.dart';
import 'providers/livestock_provider.dart';
import 'providers/leaf_disease_provider.dart';
import 'providers/irrigation_provider.dart';
import 'screens/splash_screen.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ArdhiApp());
}

class ArdhiApp extends StatelessWidget {
  const ArdhiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CropProvider()),
        ChangeNotifierProvider(create: (_) => LivestockProvider()),
      ChangeNotifierProvider(create: (_) => LeafDiseaseProvider()),
        ChangeNotifierProvider(create: (_) => IrrigationProvider()),
      ],
      child: MaterialApp(
        title: 'ARDHI',
        debugShowCheckedModeBanner: false,
        theme: ArdhiTheme.light,
        home: const SplashScreen(),
      ),
    );
  }
}
