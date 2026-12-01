import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil_plus/flutter_screenutil_plus.dart';
import 'package:garden/account_page.dart';
import 'package:garden/services/app_settings_storage.dart';
import 'package:garden/services/auth_service.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:garden/ui/colors.dart';
import 'package:hugeicons_pro/hugeicons.dart';

/// Ekran genişliği bu değerin üstündeyse tablet/iPad arayüzü kullanılır.
const double kTabletBreakpoint = 600;

const String kAvatarUrl =
    "https://i.pinimg.com/736x/9a/35/a0/9a35a03f47f5ffa629b5e91130c75ecd.jpg";

/// ---------------------------------------------------------------------------
/// MODEL
/// ---------------------------------------------------------------------------
class SettingsItem {
  final String id;
  final String title;
  final IconData icon;
  final String? trailingText;

  /// Sağ tarafta (tablet) ya da yeni sayfada (telefon) gösterilecek içerik.
  final WidgetBuilder builder;

  const SettingsItem({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
    this.trailingText,
  });
}

class SettingsGroup {
  final String title;
  final List<SettingsItem> items;

  const SettingsGroup({required this.title, required this.items});
}

/// Menü tek yerde tanımlı; hem telefon hem tablet aynı veriyi kullanır.
final List<SettingsGroup> settingsGroups = [
  SettingsGroup(
    title: "Genel",
    items: [
      SettingsItem(
        id: "notifications",
        title: "Bildirimler",
        icon: HugeIconsStroke.notification01,
        builder: (_) => const _PlaceholderContent(title: "Plan & Subscription"),
      ),
      SettingsItem(
        id: "appearance",
        title: "Görünüm",
        icon: HugeIconsStroke.paintBoard,
        builder: (_) => const _PlaceholderContent(title: "Settings"),
      ),
      SettingsItem(
        id: "language",
        title: "Dil",
        icon: HugeIconsStroke.global,
        builder: (_) => const _PlaceholderContent(title: "Language"),
      ),
    ],
  ),
  SettingsGroup(
    title: "Güvenlik",
    items: [
      SettingsItem(
        id: "preferences",
        title: "Preferences",
        icon: Icons.tune_rounded,
        builder: (_) => const _PlaceholderContent(title: "Preferences"),
      ),
      SettingsItem(
        id: "privacy",
        title: "Privacy Policy",
        icon: Icons.shield_outlined,
        builder: (_) => const _PlaceholderContent(title: "Privacy Policy"),
      ),
      SettingsItem(
        id: "help",
        title: "Help & Support",
        icon: Icons.help_outline_rounded,
        builder: (_) => const _PlaceholderContent(title: "Help & Support"),
      ),
    ],
  ),
  SettingsGroup(
    title: "Destek",
    items: [
      SettingsItem(
        id: "feedback",
        title: "Feedback",
        icon: Icons.chat_bubble_outline_rounded,
        builder: (_) => const _PlaceholderContent(title: "Feedback"),
      ),
    ],
  ),
];

/// ---------------------------------------------------------------------------
/// ANA SAYFA: ekran genişliğine göre telefon / tablet seçer
/// ---------------------------------------------------------------------------
class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= kTabletBreakpoint;
        return isTablet ? const _TabletSettings() : const _PhoneSettings();
      },
    );
  }
}

/// ---------------------------------------------------------------------------
/// TELEFON: görseldeki gibi tek sütun liste, tıklayınca yeni sayfa açılır
/// ---------------------------------------------------------------------------
class _PhoneSettings extends StatelessWidget {
  const _PhoneSettings();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyColors().isDark(context)
          ? MyColors().darkbg
          : MyColors().bg,
      body: Stack(
        children: [
          ListView(
            physics: BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              SizedBox(height: context.h(160)),
              const _ProfileCard(),
              const SizedBox(height: 24),
              const _UpgradeBanner(),
              const SizedBox(height: 24),
              for (final group in settingsGroups) ...[
                _MenuGroupCard(
                  group: group,
                  onTap: (item) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _PhoneDetailPage(item: item),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ],
          ),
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
                                      "Ayarlar",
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
        ],
      ),
    );
  }
}

class _PhoneDetailPage extends StatelessWidget {
  final SettingsItem item;

  const _PhoneDetailPage({required this.item});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(item.title)),
      body: item.builder(context),
    );
  }
}

/// ---------------------------------------------------------------------------
/// TABLET / iPAD: sol menü (flex 2) + sağ içerik (flex 10)
/// ---------------------------------------------------------------------------
class _TabletSettings extends StatefulWidget {
  const _TabletSettings();

  @override
  State<_TabletSettings> createState() => _TabletSettingsState();
}

class _TabletSettingsState extends State<_TabletSettings> {
  late SettingsItem _selected = settingsGroups.first.items.first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      body: SafeArea(
        child: Row(
          children: [
            // MENÜ
            Expanded(
              flex: 4,
              child: Container(
                color: CupertinoColors.systemGrey6,
                child: _TabletMenu(
                  selectedId: _selected.id,
                  onSelect: (item) => setState(() => _selected = item),
                ),
              ),
            ),
            const VerticalDivider(width: 1, color: CupertinoColors.systemGrey5),
            // İÇERİK
            Expanded(
              flex: 10,
              child: Container(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: KeyedSubtree(
                      key: ValueKey(_selected.id),
                      child: _selected.builder(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabletMenu extends StatelessWidget {
  final String selectedId;
  final ValueChanged<SettingsItem> onSelect;

  const _TabletMenu({required this.selectedId, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const _ProfileCard(compact: true),
        const SizedBox(height: 12),
        for (final group in settingsGroups) ...[
          for (final item in group.items)
            _TabletMenuTile(
              item: item,
              selected: item.id == selectedId,
              onTap: () => onSelect(item),
            ),
        ],
      ],
    );
  }
}

class _TabletMenuTile extends StatelessWidget {
  final SettingsItem item;
  final bool selected;
  final VoidCallback onTap;

  const _TabletMenuTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : Colors.black87;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? const Color(0xFF2E9E5B) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Icon(item.icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// ORTAK PARÇALAR
/// ---------------------------------------------------------------------------
class _ProfileCard extends StatelessWidget {
  final bool compact;

  const _ProfileCard({this.compact = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => AccountPage()),
        );
      },
      child: ListenableBuilder(
        listenable: AuthService.instance,
        builder: (context, _) {
          final auth = AuthService.instance;

          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: MyColors().isDark(context)
                  ? MyColors().darkCard
                  : Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Hero(
                  tag: "pfp_image",
                  child: CircleAvatar(
                    radius: compact ? 25 : 35,
                    backgroundImage: auth.avatarUrl.isNotEmpty
                        ? NetworkImage(auth.avatarUrl)
                        : null,
                    child: auth.avatarUrl.isEmpty
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: MyColors().isDark(context)
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                      Text(
                        auth.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: CupertinoColors.systemGrey4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: CupertinoColors.systemGrey4,
                  ),
              ],
            ),
          );
        }
      ),
    );
  }
}

class _UpgradeBanner extends StatelessWidget {
  const _UpgradeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF111111), Color(0xFF3A3A3A)],
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFF2F5BFF), size: 32),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Upgrade to Pro",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Unlock shared budgets, AI insights, receipt scanning, and advanced analytics.",
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white24),
            ),
            child: const Text("Upgrade"),
          ),
        ],
      ),
    );
  }
}

class _MenuGroupCard extends StatelessWidget {
  final SettingsGroup group;
  final ValueChanged<SettingsItem> onTap;

  const _MenuGroupCard({required this.group, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(context.r(32)),
          child: Container(
            decoration: BoxDecoration(
              color: MyColors().isDark(context)
                  ? MyColors().darkCard
                  : Colors.white,
            ),
            padding: EdgeInsets.symmetric(vertical: 8),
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
                              color: MyColors().isDark(context)
                                  ? CupertinoColors.secondarySystemFill
                                  : CupertinoColors.systemGrey6,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              group.items[i].icon,
                              color: MyColors().isDark(context)
                                  ? Colors.white
                                  : Colors.black,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              group.items[i].title,
                              style: TextStyle(
                                fontSize: 14,
                                color: MyColors().isDark(context)
                                    ? Colors.white
                                    : Colors.black,
                              ),
                            ),
                          ),
                          if (group.items[i].trailingText != null)
                            Text(
                              group.items[i].trailingText!,
                              style: const TextStyle(color: Colors.black45),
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
        ),
      ],
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  final String title;

  const _PlaceholderContent({required this.title});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
  }
}
