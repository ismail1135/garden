import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dart:async';

import 'package:garden/auth/login_and_signup.dart';

import '../settings.dart';

class Onboard extends StatefulWidget {
  const Onboard({super.key});

  @override
  State<Onboard> createState() => _OnboardState();
}

class _OnboardState extends State<Onboard> {

  final int _initialPage = 10000;

  late final PageController _pageController;
  Timer? _timer;

  final List<String> _items = [
    "Earn",
    "Spend",
    "Invest",
  ];


  @override
  void initState() {
    super.initState();

    _pageController = PageController(
      initialPage: _initialPage,
      viewportFraction: 0.34,
    );

    // İlk açılışta 2 saniye bekle.
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;

      _timer = Timer.periodic(
        const Duration(seconds: 5),
            (_) {
          if (!_pageController.hasClients) return;

          _pageController.animateToPage(
            (_pageController.page ?? _initialPage).round() + 1,
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeInCubic,
          );
        },
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: LayoutBuilder(
        builder: (context,constraints) {
        final isTablet = constraints.maxWidth >= kTabletBreakpoint;
          return isTablet ? Row(
            children: [
              Flexible(
                flex: 8,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.white, CupertinoColors.activeBlue],
                            begin: AlignmentGeometry.topCenter,
                            end: AlignmentGeometry.bottomCenter,
                            stops: [0.4, 1],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      bottom: 32,
                      left: 24,
                      right: 24,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Spacer(),
                          buildAnimatedItems(),
                          Spacer(),
                          Text("~Çizerin adı",style: TextStyle(fontSize: 14, color: Colors.white70),),
                          SizedBox(height: 24,),
                          Text(
                            "Dünyayı süslemeye\nhazır mısın?",
                            style: TextStyle(
                              fontSize: 24,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 8,),
                          Text("Boş bir dünyada, onu süslemen için seni bekliyor.",style: TextStyle(fontSize: 14, color: Colors.white70),),
                          SizedBox(height: 24,),
                          CupertinoButton(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context)=>LoginAndSignup()));
                            },
                            color: Colors.white,
                            foregroundColor: Colors.black,
                            borderRadius: BorderRadius.circular(100),
                            minimumSize: Size(double.infinity, 60),
                            child: Text(
                              "Devam Et",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(flex: 10,child: Container(color: Colors.white,),)
            ],
          ) : Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.white, CupertinoColors.activeBlue],
                        begin: AlignmentGeometry.topCenter,
                        end: AlignmentGeometry.bottomCenter,
                        stops: [0.4, 1],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  bottom: 32,
                  left: 24,
                  right: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Spacer(),
                      buildAnimatedItems(),
                      Spacer(),
                      Text("~Çizerin adı",style: TextStyle(fontSize: 14, color: Colors.white70),),
                      SizedBox(height: 24,),
                      Text(
                        "Dünyayı süslemeye\nhazır mısın?",
                        style: TextStyle(
                          fontSize: 24,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 8,),
                      Text("Boş bir dünyada, onu süslemen için seni bekliyor.",style: TextStyle(fontSize: 14, color: Colors.white70),),
                      SizedBox(height: 24,),
                      CupertinoButton(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context)=>LoginAndSignup()));
                        },
                        color: Colors.white,
                        foregroundColor: Colors.black,
                        borderRadius: BorderRadius.circular(100),
                        minimumSize: Size(double.infinity, 60),
                        child: Text(
                          "Devam Et",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }
  Widget buildAnimatedItems() {
    return SizedBox(
      height: 250,
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          final item = _items[index % _items.length];

          return AnimatedBuilder(
            animation: _pageController,
            builder: (context, child) {
              final currentPage = _pageController.hasClients
                  ? _pageController.page ?? _initialPage.toDouble()
                  : _initialPage.toDouble();

              final distance = (index - currentPage).abs();

              final emphasis = (1 - distance).clamp(0.0, 1.0);

              final fontSize = 24 + (7 * emphasis);

              final color = Color.lerp(
                Colors.black.withOpacity(0.12),
                Colors.black,
                emphasis,
              );

              return SizedBox(
                height: 58,
                child: Center(
                  child: Row(
                    children: [
                      Opacity(
                        opacity: item == "Spend" ? emphasis : 0,
                        child: Container(
                          width: 42,
                          height: 30,
                          margin: const EdgeInsets.only(right: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF9252F5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.star,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),

                      Text(
                        item,
                        style: TextStyle(
                          fontSize: fontSize,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
