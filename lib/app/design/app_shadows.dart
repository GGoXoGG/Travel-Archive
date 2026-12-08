import 'package:flutter/material.dart';

abstract final class AppShadows {
  static const List<BoxShadow> none = <BoxShadow>[];

  static const List<BoxShadow> softCard = <BoxShadow>[
    BoxShadow(color: Color(0x1F7B5A2D), blurRadius: 24, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x14FFFFFF), blurRadius: 1, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> raisedPanel = <BoxShadow>[
    BoxShadow(color: Color(0x24745B3D), blurRadius: 34, offset: Offset(0, 16)),
    BoxShadow(color: Color(0x0F000000), blurRadius: 1, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> floatingAction = <BoxShadow>[
    BoxShadow(color: Color(0x332B2821), blurRadius: 20, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> subtleInset = <BoxShadow>[
    BoxShadow(color: Color(0x12FFFFFF), blurRadius: 1, offset: Offset(0, 1)),
  ];
}
