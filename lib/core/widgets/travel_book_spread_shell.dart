import 'package:flutter/material.dart';

/// Canonical paper coordinates, scaled together with the spine and cover.
class TravelBookSpreadShell extends StatelessWidget {
  const TravelBookSpreadShell({
    super.key,
    required this.firstPage,
    this.secondPage,
  });
  final Widget firstPage;
  final Widget? secondPage;
  static const pageRatio = 297 / 210;
  static bool fits({required double width, required double height}) =>
      width >= 560 && height >= 180;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xffded7c9) : const Color(0xfffffcf4);
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.contain,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: dark ? const Color(0xff413a32) : const Color(0xff9e8765),
            borderRadius: BorderRadius.circular(5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i == 1)
                  Container(width: 12, height: 630, color: Colors.black26),
                SizedBox(
                  key: ValueKey('travel-book-spread-page-$i'),
                  width: 891,
                  height: 630,
                  child: ColoredBox(
                    color: paper,
                    child: i == 0
                        ? firstPage
                        : secondPage ??
                              const SizedBox.expand(
                                key: Key('travel-book-blank-page'),
                              ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
