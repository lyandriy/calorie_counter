import 'package:flutter/material.dart';

import '../theme.dart';
import 'icon_tile.dart';

// Una pestaña: su icono, su color (el de su baldosa) y su nombre.
typedef AppTab = ({IconData icon, Color color, String label});

// El orden tiene que coincidir con el de las pantallas en root_screen.dart.
const List<AppTab> appTabs = [
  (icon: Icons.today_rounded, color: AppColors.accent, label: 'Hoy'),
  (icon: Icons.calendar_month_rounded, color: AppColors.fat, label: 'Plan'),
  (icon: Icons.menu_book_rounded, color: AppColors.carbs, label: 'Recetas'),
  (icon: Icons.insights_rounded, color: AppColors.violet, label: 'Progreso'),
  (icon: Icons.kitchen_rounded, color: AppColors.fiber, label: 'Despensa'),
  (icon: Icons.monitor_weight_rounded, color: AppColors.protein, label: 'Cuerpo'),
  (icon: Icons.settings_rounded, color: AppColors.textMuted, label: 'Ajustes'),
];

// La pestaña que se está mostrando. El menú la cambia y RootScreen la escucha.
final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

// El botón del menú: al pulsarlo se despliega una columna con las baldosas de
// las pestañas. Uso: AppBar(leading: menuButton(context), ...)
Widget menuButton(BuildContext context) {
  return PopupMenuButton<int>(
    tooltip: 'Menú',
    icon: const IconTile(icon: Icons.grid_view_rounded, color: AppColors.accent, size: 36),
    position: PopupMenuPosition.under,
    constraints: const BoxConstraints(minWidth: 64, maxWidth: 72),
    onSelected: (value) => currentTab.value = value,
    itemBuilder: (context) => [
      for (var i = 0; i < appTabs.length; i++)
        PopupMenuItem<int>(
          value: i,
          height: 52,
          child: Center(
            child: Tooltip(
              message: appTabs[i].label,
              child: Container(
                // La pestaña abierta, con un borde de su color.
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: i == currentTab.value ? appTabs[i].color : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                padding: const EdgeInsets.all(2),
                child: IconTile(icon: appTabs[i].icon, color: appTabs[i].color, size: 36),
              ),
            ),
          ),
        ),
    ],
  );
}
