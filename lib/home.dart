import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:garden/settings.dart';
import 'package:garden/ui/bubble_buttons.dart';
import 'package:hugeicons_pro/hugeicons.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: Image.network("https://i.pinimg.com/1200x/42/66/78/426678e045ef3735c392cd071b2993bb.jpg",fit: BoxFit.cover,)),
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Hero(
                    tag: "pfp_image",
                    child: BuildBubbleButton(
                      targetH: 64,
                      targetW: 64,
                      callback: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context)=> Settings()));
                      },
                      decorationImage: NetworkImage(
                        "https://i.pinimg.com/736x/5f/7c/d0/5f7cd09ab52f4fe1cd915c863e86f4b2.jpg",
                    
                      ),
                      icon: SizedBox(),
                    ),
                  ),
                  Row(
                    spacing: 10,
                    children: [
                      Icon(HugeIconsStroke.scanImage),
                      Text("Burayı kaydet"),
                    ],
                  ),
                  BuildBubbleButton(
                    targetH: 64,
                    targetW: 64,
                    color: CupertinoColors.tertiarySystemFill,
                    callback: () {},
                    icon: Icon(HugeIconsStroke.add01,size: 28,),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
