import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:garden/services/app_settings_storage.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:garden/ui/colors.dart';
import 'package:hugeicons_pro/hugeicons.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: MyColors().isDark(context) ? MyColors().darkbg : MyColors().bg,body: Stack(children: [
      Positioned.fill(child: SizedBox()),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SizedBox(
          width: double.infinity,
          height: context.h(180),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          (MyColors().isDark(context)
                              ? MyColors().darkbg
                              : MyColors().bg)
                              .withOpacity(0.9),
                          (MyColors().isDark(context)
                              ? const Color(0x00000000)
                              : const Color(0x00FFFFFF))
                              .withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.4, 0.8],
                      ),
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder(
                valueListenable: AppSettingsStorage.langNotifier,
                builder: (context, langCode, child) {
                  return Column(
                    children: [
                      SizedBox(height: context.h(70)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          spacing: 10,
                          children: [
                            BuildBubbleButton(
                              targetW: 50,
                              targetH: 50,
                              color: MyColors().isDark(context)
                                  ? CupertinoColors.tertiaryLabel
                                  : Colors.white60,
                              callback: () {
                                Navigator.pop(context);
                              },
                              icon: Icon(
                                HugeIconsStroke.arrowLeft01,
                                size: 32,
                                color: MyColors().isDark(context)
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 500),
                                child: Text(
                                  "Bildirimler",
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: context.sp(22),
                                    fontWeight: FontWeight.bold,
                                    color: MyColors().isDark(context)
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 50),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    ],),);
  }
}
