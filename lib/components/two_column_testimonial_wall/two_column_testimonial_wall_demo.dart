import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';
import 'two_column_testimonial_wall.dart';

const _reviews = [
  WallTestimonial(
    name: 'Seoyun Kim',
    role: 'Startup founder',
    before: 'Since we adopted it, ',
    highlight: 'our meetings were cut in half.',
    after: ' Everyone checks progress on their own.',
  ),
  WallTestimonial(
    name: 'Junho Lee',
    role: 'Frontend developer',
    before: 'It barely needs setup. ',
    highlight: 'The whole team moved over in 10 minutes.',
    avatarColor: Color(0xff0ea5e9),
  ),
  WallTestimonial(
    name: 'Haeun Park',
    role: 'Marketer',
    before: 'Seeing every campaign date on one screen means ',
    highlight: 'nothing slips anymore.',
    avatarColor: Color(0xffec4899),
  ),
  WallTestimonial(
    name: 'Minjae Jung',
    role: 'Product designer',
    highlight: 'Design reviews got so much faster.',
    after: ' I love that comments sit right on the screen.',
    avatarColor: Color(0xff10b981),
  ),
  WallTestimonial(
    name: 'Yuna Choi',
    role: 'Support lead',
    before: 'Inquiries sort themselves, so ',
    highlight: 'our reply time dropped 40%.',
    avatarColor: Color(0xfff59e0b),
  ),
  WallTestimonial(
    name: 'Doyun Han',
    role: 'Solo founder',
    before: 'Even working alone, things stay organized ',
    highlight: 'as if I had a team.',
    after: ' And the price is easy.',
    avatarColor: Color(0xff8b5cf6),
  ),
  WallTestimonial(
    name: 'Jia Yoon',
    role: 'HR manager',
    before: 'With onboarding as a template, new hires say ',
    highlight: 'their first week got easier.',
    avatarColor: Color(0xffef4444),
  ),
  WallTestimonial(
    name: 'Taemin Oh',
    role: 'Data analyst',
    highlight: 'No more building reports by hand every week.',
    after: ' They pile up on their own.',
    avatarColor: Color(0xff14b8a6),
  ),
];

Widget _preview(
  BuildContext context, {
  bool animate = true,
  double? frozenAt,
}) => ColoredBox(
  color: Theme.of(context).brightness == Brightness.dark
      ? const Color(0xff07080d)
      : const Color(0xfff4f2ee),
  child: Center(
    child: TwoColumnTestimonialWall(
      reviews: _reviews,
      rating: '4.9',
      reviewCount: '2,341 reviews',
      animate: animate,
      frozenAt: frozenAt,
    ),
  ),
);

final twoColumnTestimonialWallDemo = ComponentDemo(
  id: 'two_column_testimonial_wall',
  builder: _preview,
  thumbnailBuilder: (context) => _preview(context, frozenAt: 2),
  scrubBuilder: (context, t) => _preview(context, frozenAt: t),
  scrubDuration: 120,
  variants: [
    DemoVariant(
      id: 'flowing',
      label: 'Flowing',
      builder: _preview,
      frozenBuilder: (context) => _preview(context, frozenAt: 0),
    ),
    DemoVariant(
      id: 'still',
      label: 'Still',
      builder: (context) => _preview(context, animate: false),
      frozenBuilder: (context) => _preview(context, frozenAt: 0),
    ),
  ],
);
