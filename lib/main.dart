import 'package:flutter/material.dart';

void main() => runApp(const TonyxApp());

/// Raíz de la aplicación. Por ahora es solo una pantalla negra (AMOLED) con el nombre;
/// el tema y la navegación reales llegan en la Fase 8.
class TonyxApp extends StatelessWidget {
  const TonyxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TONYX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3B82F6),
          brightness: Brightness.dark,
        ).copyWith(surface: Colors.black),
      ),
      home: const Scaffold(
        body: Center(
          child: Text(
            'TONYX',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
            ),
          ),
        ),
      ),
    );
  }
}