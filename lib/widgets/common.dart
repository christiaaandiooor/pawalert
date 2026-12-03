// Widgets reutilizables entre pantallas de PawAlert.
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/paw_store.dart';
import '../theme/app_colors.dart';

// ---------------------------------------------------------------------------
// Barra superior: flecha de regreso + título
// ---------------------------------------------------------------------------
class PawAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;

  const PawAppBar({super.key, required this.title, this.actions});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: AppColors.text,
      titleSpacing: 0,
      title: Text(
        title,
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
      actions: actions,
    );
  }
}

// ---------------------------------------------------------------------------
// Etiqueta de sección (ej. "FOTO DE LA MASCOTA")
// ---------------------------------------------------------------------------
class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: AppColors.label,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Caja para subir foto. Si ya hay foto elegida, la muestra en grande.
// ---------------------------------------------------------------------------
class UploadBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double height;
  final Uint8List? photo;
  final VoidCallback? onTap;

  const UploadBox({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = 'toca para seleccionar',
    this.height = 140,
    this.photo,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photo != null;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: hasPhoto ? 220 : height,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: hasPhoto ? AppColors.seenFg : AppColors.surfaceBorder,
              width: 1.5,
            ),
          ),
          child: hasPhoto
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.memory(photo!, fit: BoxFit.cover),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit, size: 14, color: Colors.white),
                            SizedBox(width: 6),
                            Text(
                              'cambiar foto',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: AppColors.textMuted, size: 30),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: TextStyle(fontSize: 13, color: AppColors.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// Foto de una mascota: del servidor (URL) o local (bytes).
class PetPhoto extends StatelessWidget {
  final Pet pet;
  final BoxFit fit;
  final double iconSize;
  final Color? iconColor;

  const PetPhoto({
    super.key,
    required this.pet,
    this.fit = BoxFit.cover,
    this.iconSize = 28,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Icon(
        pet.icon,
        color: iconColor ?? AppColors.textMuted,
        size: iconSize,
      ),
    );
    if (pet.photoBytes != null) {
      return Image.memory(pet.photoBytes!, fit: fit);
    }
    if (pet.photoUrl != null) {
      return Image.network(
        pet.photoUrl!,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return fallback;
  }
}

// ---------------------------------------------------------------------------
// Miniatura de mascota: su foto si la tiene, si no, su ícono.
// ---------------------------------------------------------------------------
class PetThumb extends StatelessWidget {
  final Pet pet;
  final double size;
  final double radius;
  final Color? iconColor;

  const PetThumb({
    super.key,
    required this.pet,
    this.size = 56,
    this.radius = 16,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.surfaceBorder),
      ),
      child: PetPhoto(pet: pet, iconSize: size / 2, iconColor: iconColor),
    );
  }
}

// ---------------------------------------------------------------------------
// Foto de perfil del usuario (o su inicial si no tiene).
// ---------------------------------------------------------------------------
class UserAvatar extends StatelessWidget {
  final double radius;

  const UserAvatar({super.key, this.radius = 34});

  @override
  Widget build(BuildContext context) {
    final store = PawStore.instance;
    final ImageProvider? image = store.avatarBytes != null
        ? MemoryImage(store.avatarBytes!)
        : store.avatarUrl != null
        ? NetworkImage(store.avatarUrl!)
        : null;
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      backgroundImage: image,
      child: image != null
          ? null
          : Text(
              store.userName.isEmpty ? '?' : store.userName[0].toUpperCase(),
              style: TextStyle(
                fontSize: radius * 0.8,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
    );
  }
}

// Círculo con la inicial de un nombre (para otras personas).
class InitialAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final Color? color;

  const InitialAvatar(this.name, {super.key, this.radius = 20, this.color});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: color ?? AppColors.primary,
      child: Text(
        name.isEmpty ? '?' : name[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Campo de texto redondeado
// ---------------------------------------------------------------------------
class PawTextField extends StatelessWidget {
  final String hint;
  final int maxLines;
  final IconData? icon;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  const PawTextField({
    super.key,
    required this.hint,
    this.maxLines = 1,
    this.icon,
    this.suffix,
    this.keyboardType,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.obscureText = false,
    this.textInputAction,
    this.autofillHints,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: AppColors.surfaceBorder),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      maxLines: maxLines,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      style: TextStyle(fontSize: 14, color: AppColors.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
        errorText: errorText,
        prefixIcon: icon == null
            ? null
            : Icon(icon, color: AppColors.textMuted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: border.copyWith(
          borderSide: BorderSide(color: AppColors.lostFg, width: 1.5),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: BorderSide(color: AppColors.lostFg, width: 1.5),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Grupo de chips de selección única (ej. Hoy / Ayer / Hace más)
// ---------------------------------------------------------------------------
class ChoiceChips extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  const ChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < options.length; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: i == selected ? AppColors.lostBg : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: i == selected
                      ? AppColors.primary
                      : AppColors.textMuted.withValues(alpha: 0.6),
                  width: 1.3,
                ),
              ),
              child: Text(
                options[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: i == selected ? AppColors.lostFg : AppColors.text,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Botón principal, ancho completo. Muestra un indicador si [loading].
// ---------------------------------------------------------------------------
class PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppColors.primary;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: loading ? null : onPressed,
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : icon == null
            ? const SizedBox.shrink()
            : Icon(icon, size: 20),
        label: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: Colors.white,
          disabledBackgroundColor: bg.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          elevation: 3,
          shadowColor: bg.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

// Botón verde con borde (acciones secundarias).
class SecondaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const SecondaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.seenBg,
          foregroundColor: AppColors.dark,
          side: BorderSide(color: AppColors.seenBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Insignia de estado (Perdido / Avistado / Encontrado)
// ---------------------------------------------------------------------------
class StatusBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const StatusBadge({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
  });

  StatusBadge.of(PetStatus status, {super.key})
    : text = status.label,
      bg = status.bg,
      fg = status.fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tarjeta de reporte (foto + nombre + detalle + insignia)
// ---------------------------------------------------------------------------
class PetCard extends StatelessWidget {
  final Pet pet;
  final String? detail;
  final VoidCallback? onTap;

  const PetCard({super.key, required this.pet, this.detail, this.onTap});

  @override
  Widget build(BuildContext context) {
    final distance = PawStore.instance.distanceTo(pet);
    final defaultDetail = [
      timeAgo(pet.lastSeen),
      if (distance != null) 'a ${formatDistance(distance)}',
      pet.place,
    ].join(' · ');
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.surfaceBorder),
          ),
          child: Row(
            children: [
              PetThumb(pet: pet),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.description.isEmpty
                          ? pet.name
                          : '${pet.name} · ${pet.description}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail ?? defaultDetail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.of(pet.status),
            ],
          ),
        ),
      ),
    );
  }
}

// Botón "Usar mi ubicación actual" para guardar las coordenadas GPS.
class LocationButton extends StatelessWidget {
  final bool locating;
  final bool hasLocation;
  final VoidCallback onPressed;

  const LocationButton({
    super.key,
    required this.locating,
    required this.hasLocation,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: locating ? null : onPressed,
      icon: locating
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              hasLocation ? Icons.check_circle : Icons.my_location_rounded,
              size: 18,
            ),
      label: Text(
        locating
            ? 'Buscando tu ubicación…'
            : hasLocation
            ? 'Ubicación guardada · usar la actual'
            : 'Usar mi ubicación actual',
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: hasLocation ? AppColors.seenFg : AppColors.dark,
        side: BorderSide(
          color: hasLocation ? AppColors.seenFg : AppColors.surfaceBorder,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}

// Muestra un aviso breve en la parte inferior.
void showPawSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
}

// Ejecuta una acción del servidor y muestra el error si falla.
// Devuelve null si hubo error.
Future<T?> runGuarded<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  try {
    return await action();
  } on BackendException catch (e) {
    if (context.mounted) showPawSnack(context, e.message);
  } catch (e) {
    debugPrint('Error inesperado: $e');
    if (context.mounted) {
      showPawSnack(context, 'Algo salió mal, intenta otra vez');
    }
  }
  return null;
}

// Diálogo de confirmación Sí / No.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String okLabel,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.background,
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(context, true),
          child: Text(okLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
