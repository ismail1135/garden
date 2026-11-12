import 'package:flutter/material.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            SizedBox(height: 100,),
            Hero(
              tag: "pfp_image",
              child: CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage(
                  "https://i.pinimg.com/736x/5f/7c/d0/5f7cd09ab52f4fe1cd915c863e86f4b2.jpg",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
