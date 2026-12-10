import 'package:flutter/material.dart';
import 'package:snipz/core/component_demo.dart';

import 'detail_side_panel_from_a_list_row.dart';

const _upgraded = 'Upgraded their plan';
const _invited = 'Invited 2 teammates';
const _payment = 'Changed payment method';

const _customers = [
  SidePanelCustomer(
    id: 'seoyeon',
    name: 'Seoyeon Kim',
    organization: 'Studio Moment',
    plan: 'Pro',
    lifetimeValue: r'$1,284',
    seats: 3,
    activity: [_upgraded, _invited],
    avatarColor: Color(0xffec4899),
  ),
  SidePanelCustomer(
    id: 'junho',
    name: 'Junho Lee',
    organization: 'Plant Lab',
    plan: 'Team',
    lifetimeValue: r'$3,920',
    seats: 12,
    activity: [_upgraded, _payment],
    avatarColor: Color(0xff0ea5e9),
  ),
  SidePanelCustomer(
    id: 'haeun',
    name: 'Haeun Park',
    organization: 'Daily Florist',
    plan: 'Free',
    lifetimeValue: r'$0',
    seats: 0,
    activity: [_invited, _payment],
    avatarColor: Color(0xff10b981),
  ),
  SidePanelCustomer(
    id: 'minjun',
    name: 'Minjun Choi',
    organization: 'Runway Coffee',
    plan: 'Pro',
    lifetimeValue: r'$642',
    seats: 2,
    activity: [_upgraded, _invited],
    avatarColor: Color(0xfff59e0b),
  ),
  SidePanelCustomer(
    id: 'yuna',
    name: 'Yuna Jung',
    organization: 'Notebook Club',
    plan: 'Team',
    lifetimeValue: r'$2,160',
    seats: 7,
    activity: [_upgraded, _payment],
    avatarColor: Color(0xff8b5cf6),
  ),
];

final detailSidePanelFromAListRowDemo = ComponentDemo(
  id: 'detail_side_panel_from_a_list_row',
  builder: (_) => const _Preview(),
  thumbnailBuilder: (_) =>
      const _Preview(initialCustomerId: 'seoyeon', interactive: false),
  variants: [
    DemoVariant(
      id: 'list',
      label: 'Customer list',
      builder: (_) => const _Preview(key: ValueKey('list')),
      frozenBuilder: (_) => const _Preview(interactive: false),
    ),
    DemoVariant(
      id: 'open',
      label: 'Details open',
      builder: (_) =>
          const _Preview(key: ValueKey('open'), initialCustomerId: 'junho'),
      frozenBuilder: (_) =>
          const _Preview(initialCustomerId: 'junho', interactive: false),
    ),
    DemoVariant(
      id: 'last-customer',
      label: 'Last customer',
      builder: (_) => const _Preview(
        key: ValueKey('last-customer'),
        initialCustomerId: 'yuna',
      ),
      frozenBuilder: (_) =>
          const _Preview(initialCustomerId: 'yuna', interactive: false),
    ),
  ],
);

class _Preview extends StatelessWidget {
  const _Preview({super.key, this.initialCustomerId, this.interactive = true});

  final String? initialCustomerId;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ColoredBox(
      color: dark ? const Color(0xff07080d) : const Color(0xfff4f2ee),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: ExcludeFocus(
              excluding: !interactive,
              child: IgnorePointer(
                ignoring: !interactive,
                child: DetailSidePanelFromAListRow(
                  key: ValueKey(initialCustomerId),
                  customers: _customers,
                  initialCustomerId: initialCustomerId,
                  animate: interactive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
