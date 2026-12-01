import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:garden/auth/onboard.dart';
import 'package:garden/services/app_settings_storage.dart';
import 'package:garden/services/auth_service.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:garden/ui/colors.dart';
import 'package:hugeicons_pro/hugeicons.dart';

class AccountSettingItem {
  final String id;
  final String title;
  final IconData icon;
  final String? trailingText;
  final WidgetBuilder builder;

  const AccountSettingItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
    this.trailingText,
  });
}

class AccountGroup {
  final String title;
  final List<AccountSettingItem> items;

  const AccountGroup({required this.title, required this.items});
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final List<AccountGroup> accountGroups = [
    AccountGroup(
      title: 'Bildirimler',
      items: [
        AccountSettingItem(
          id: 'notifications',
          title: 'Bildirim Ayarları',
          icon: HugeIconsStroke.notification02,
          builder: (context) => const SizedBox(),
        ),
      ],
    ),
    AccountGroup(
      title: 'Hesap Ayarları',
      items: [
        AccountSettingItem(
          id: 'resetpass',
          title: 'Şifreyi güncelle',
          icon: HugeIconsStroke.securityCheck,
          builder: (context) => const SizedBox(),
        ),
        AccountSettingItem(
          id: 'freeze_account',
          title: 'Hesabı dondur',
          icon: HugeIconsStroke.snow,
          builder: (context) => const SizedBox(),
        ),
        AccountSettingItem(
          id: 'delete_account',
          title: 'Hesabı sil',
          icon: HugeIconsStroke.flower,
          builder: (context) => const SizedBox(),
        ),
      ],
    ),
  ];

  void _onTap(AccountSettingItem item) {
    Navigator.push(context, MaterialPageRoute(builder: item.builder));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = MyColors().isDark(context);

    return ListenableBuilder(
      listenable: AuthService.instance,
      builder: (context, _) {
        final auth = AuthService.instance;

        return Scaffold(
          backgroundColor: isDark ? MyColors().darkbg : MyColors().bg,
          body: Stack(
            children: [
              Positioned.fill(
                left: 16,
                right: 16,
                child: ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  children: [
                    const SizedBox(height: 140),
                    Center(
                      child: Stack(
                        children: [
                          CircleAvatar(radius: 75),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: BuildBubbleButton(
                              callback: () {},
                              icon: Icon(HugeIconsSolid.edit04),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Center(
                      child: Text(
                        auth.displayName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        auth.email,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    for (final group in accountGroups) ...[
                      Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 12),
                        child: Text(
                          group.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      _MenuGroupCard(group: group, onTap: _onTap),
                      const SizedBox(height: 24),
                    ],
                    CupertinoButton(
                      onPressed: () async {
                        await auth.signOut();

                        if (mounted) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (context) => Onboard()),
                          );
                        }
                      },
                      color: CupertinoColors.destructiveRed,
                      disabledColor: Colors.black54,
                      foregroundColor: Colors.white,
                      borderRadius: BorderRadius.circular(100),
                      minimumSize: const Size(double.infinity, 60),
                      child: const Text(
                        'Çıkış Yap',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 32),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: context.h(180),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  (isDark ? MyColors().darkbg : MyColors().bg)
                                      .withOpacity(0.9),
                                  Colors.transparent,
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
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Row(
                                  children: [
                                    BuildBubbleButton(
                                      targetW: 50,
                                      targetH: 50,
                                      color: isDark
                                          ? CupertinoColors.tertiaryLabel
                                          : Colors.white60,
                                      callback: () {
                                        Navigator.pop(context);
                                      },
                                      icon: Icon(
                                        HugeIconsStroke.arrowLeft01,
                                        size: 32,
                                        color: isDark
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 500,
                                        ),
                                        child: Text(
                                          'Hesap',
                                          key: const ValueKey('account_title'),
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: context.sp(22),
                                            fontWeight: FontWeight.bold,
                                            color: isDark
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 50),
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
            ],
          ),
        );
      },
    );
  }
}

class _MenuGroupCard extends StatelessWidget {
  final AccountGroup group;
  final ValueChanged<AccountSettingItem> onTap;

  const _MenuGroupCard({required this.group, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = MyColors().isDark(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(context.r(32)),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? MyColors().darkCard : Colors.white,
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            for (int i = 0; i < group.items.length; i++) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(group.items[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 45,
                        width: 45,
                        decoration: BoxDecoration(
                          color: isDark
                              ? CupertinoColors.secondarySystemFill
                              : CupertinoColors.systemGrey6,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          group.items[i].icon,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          group.items[i].title,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      if (group.items[i].trailingText != null)
                        Text(
                          group.items[i].trailingText!,
                          style: TextStyle(
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                        ),
                      const SizedBox(width: 8),
                      const Icon(
                        HugeIconsStroke.arrowRight01,
                        color: CupertinoColors.systemGrey4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
