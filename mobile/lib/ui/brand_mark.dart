import 'package:flutter/material.dart';

class BrandMark extends StatelessWidget {
  final double width;
  final bool crestOnly;

  const BrandMark({super.key, this.width = 160, this.crestOnly = false});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      crestOnly
          ? 'assets/brand/merishaw-crest.png'
          : 'assets/brand/merishaw-logo.png',
      width: width,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'Merishaw School',
    );
  }
}
