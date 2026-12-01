import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:garden/auth/onboard.dart';
import 'package:garden/home.dart';
import 'package:garden/services/auth_gate.dart';
import 'package:garden/services/auth_service.dart';
import 'package:garden/ui/colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  await AuthService.instance.init().timeout(
    const Duration(seconds: 6),
    onTimeout: () {},
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: MyColors().isDark(context)
            ? Brightness.dark
            : Brightness.light,

        scaffoldBackgroundColor: MyColors().isDark(context)
            ? MyColors().darkbg
            : MyColors().bg,

        canvasColor: MyColors().isDark(context)
            ? MyColors().darkbg
            : MyColors().bg,

        textTheme: ThemeData(
          brightness: MyColors().isDark(context)
              ? Brightness.dark
              : Brightness.light,
        ).textTheme.apply(
          bodyColor: MyColors().isDark(context)
              ? Colors.white
              : Colors.black,
          displayColor: MyColors().isDark(context)
              ? Colors.white
              : Colors.black,
        ),
      ),

      builder: (context, child) {
        const systemStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
          systemStatusBarContrastEnforced: false,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarIconBrightness: Brightness.light,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemStyle,
          child: child!,
        );
      },

      home: AuthGate(),
    );
  }
}

