import 'package:flutter/material.dart';

// Una pestaña: su icono (normal y seleccionado) y su nombre.
typedef AppTab = ({IconData icon, IconData selectedIcon, String label});

// El orden tiene que coincidir con el de las pantallas en root_screen.dart.
const List<AppTab> appTabs = [
  (icon: Icons.today_outlined, selectedIcon: Icons.today, label: 'Hoy'),
  (icon: Icons.calendar_month_outlined, selectedIcon: Icons.calendar_month, label: 'Plan'),
  (icon: Icons.menu_book_outlined, selectedIcon: Icons.menu_book, label: 'Recetas'),
  (icon: Icons.insights_outlined, selectedIcon: Icons.insights, label: 'Progreso'),
  (icon: Icons.kitchen_outlined, selectedIcon: Icons.kitchen, label: 'Despensa'),
  (icon: Icons.monitor_weight_outlined, selectedIcon: Icons.monitor_weight, label: 'Cuerpo'),
  (icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Ajustes'),
];

// La pestaña que se está mostrando. El menú la cambia y RootScreen la escucha.
final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

// El botón ☰: al pulsarlo se despliega un menú con los iconos de las pestañas.
// Uso: AppBar(leading: menuButton(context), ...)
Widget menuButton(BuildContext context) {
  final colors = Theme.of(context).colorScheme;

  return PopupMenuButton<int>(
    tooltip: 'Menú',
    icon: const Icon(Icons.menu),
    position: PopupMenuPosition.under,
    constraints: const BoxConstraints(minWidth: 56, maxWidth: 72),
    onSelected: (value) => currentTab.value = value,
    itemBuilder: (context) => [
      for (var i = 0; i < appTabs.length; i++)
        PopupMenuItem<int>(
          value: i,
          child: Center(
            child: Tooltip(
              message: appTabs[i].label,
              child: Icon(
                i == currentTab.value
                    ? appTabs[i].selectedIcon
                    : appTabs[i].icon,
                color: i == currentTab.value ? colors.primary : null,
              ),
            ),
          ),
        ),
    ],
  );
}
