import 'package:flutter/material.dart';

/// A customizable button widget for TinderoOS
/// Supports different variants, sizes, and loading states
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final ButtonSize size;
  final bool isLoading;
  final bool isFullWidth;
  final IconData? icon;
  final double borderRadius;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.medium,
    this.isLoading = false,
    this.isFullWidth = false,
    this.icon,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final button = _buildButton(context);
    
    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Widget _buildButton(BuildContext context) {
    final colors = _getColors(context);
    final padding = _getPadding();
    final fontSize = _getFontSize();
    final iconSize = _getIconSize();

    if (isLoading) {
      return ElevatedButton(
        onPressed: null,
        style: _getButtonStyle(colors),
        child: Padding(
          padding: padding,
          child: SizedBox(
            height: iconSize,
            width: iconSize,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      );
    }

    return ElevatedButton(
      onPressed: onPressed,
      style: _getButtonStyle(colors),
      child: Padding(
        padding: padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: iconSize),
              const SizedBox(width: 8),
            ],
            Text(
              text,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  ButtonStyle _getButtonStyle(_ButtonColors colors) {
    return ElevatedButton.styleFrom(
      backgroundColor: colors.backgroundColor,
      foregroundColor: colors.foregroundColor,
      elevation: colors.elevation,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        side: colors.borderSide != null
            ? BorderSide(color: colors.borderSide!)
            : BorderSide.none,
      ),
      disabledBackgroundColor: colors.disabledBackgroundColor,
      disabledForegroundColor: colors.disabledForegroundColor,
    );
  }

  _ButtonColors _getColors(BuildContext context) {
    switch (variant) {
      case ButtonVariant.primary:
        return _ButtonColors(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.green.shade200,
          disabledForegroundColor: Colors.white70,
          elevation: 2,
        );
      case ButtonVariant.secondary:
        return _ButtonColors(
          backgroundColor: Colors.grey.shade200,
          foregroundColor: Colors.grey.shade800,
          disabledBackgroundColor: Colors.grey.shade100,
          disabledForegroundColor: Colors.grey.shade400,
          elevation: 1,
        );
      case ButtonVariant.success:
        return _ButtonColors(
          backgroundColor: Colors.green.shade700,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.green.shade300,
          disabledForegroundColor: Colors.white70,
          elevation: 2,
        );
      case ButtonVariant.danger:
        return _ButtonColors(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.red.shade200,
          disabledForegroundColor: Colors.white70,
          elevation: 2,
        );
      case ButtonVariant.warning:
        return _ButtonColors(
          backgroundColor: Colors.orange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.orange.shade200,
          disabledForegroundColor: Colors.white70,
          elevation: 2,
        );
      case ButtonVariant.outline:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.green,
          disabledBackgroundColor: Colors.green.shade50,
          disabledForegroundColor: Colors.green.shade200,
          borderSide: Colors.green,
          elevation: 0,
        );
      case ButtonVariant.outlineDanger:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.red,
          disabledBackgroundColor: Colors.red.shade50,
          disabledForegroundColor: Colors.red.shade200,
          borderSide: Colors.red,
          elevation: 0,
        );
      case ButtonVariant.text:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.green,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: Colors.green.shade200,
          elevation: 0,
        );
      case ButtonVariant.textDanger:
        return _ButtonColors(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.red,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: Colors.red.shade200,
          elevation: 0,
        );
    }
  }

  EdgeInsets _getPadding() {
    switch (size) {
      case ButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 12, vertical: 8);
      case ButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 20, vertical: 12);
      case ButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 28, vertical: 16);
    }
  }

  double _getFontSize() {
    switch (size) {
      case ButtonSize.small:
        return 12;
      case ButtonSize.medium:
        return 14;
      case ButtonSize.large:
        return 16;
    }
  }

  double _getIconSize() {
    switch (size) {
      case ButtonSize.small:
        return 16;
      case ButtonSize.medium:
        return 20;
      case ButtonSize.large:
        return 24;
    }
  }
}

/// Button color configuration
class _ButtonColors {
  final Color backgroundColor;
  final Color foregroundColor;
  final Color disabledBackgroundColor;
  final Color disabledForegroundColor;
  final double elevation;
  final Color? borderSide;

  const _ButtonColors({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.disabledBackgroundColor,
    required this.disabledForegroundColor,
    required this.elevation,
    this.borderSide,
  });
}

/// Button style variants
enum ButtonVariant {
  primary,
  secondary,
  success,
  danger,
  warning,
  outline,
  outlineDanger,
  text,
  textDanger,
}

/// Button size options
enum ButtonSize {
  small,
  medium,
  large,
}

// ========== HELPER EXTENSIONS ==========

/// Extension for creating common button configurations
extension CustomButtonExtension on CustomButton {
  /// Creates a primary button
  static CustomButton primary({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.primary,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates a secondary button
  static CustomButton secondary({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.secondary,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates a danger (red) button
  static CustomButton danger({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.danger,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates a success (green) button
  static CustomButton success({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.success,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates a warning (orange) button
  static CustomButton warning({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.warning,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates an outline button
  static CustomButton outline({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.outline,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates an outline danger button
  static CustomButton outlineDanger({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.outlineDanger,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }

  /// Creates a text button
  static CustomButton text({
    required String text,
    required VoidCallback onPressed,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    IconData? icon,
  }) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      variant: ButtonVariant.text,
      size: size,
      isLoading: isLoading,
      isFullWidth: isFullWidth,
      icon: icon,
    );
  }
}

// ========== REUSABLE ACTION BUTTONS ==========

/// A floating action button for adding new items
class AddFloatingButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String? tooltip;

  const AddFloatingButton({
    super.key,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      backgroundColor: Colors.green,
      child: const Icon(Icons.add, color: Colors.white),
      tooltip: tooltip ?? 'Add',
    );
  }
}

/// A back button with optional confirmation
class BackButtonWithConfirm extends StatelessWidget {
  final VoidCallback? onBack;
  final String? confirmMessage;

  const BackButtonWithConfirm({
    super.key,
    this.onBack,
    this.confirmMessage,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () async {
        if (confirmMessage != null) {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Go Back?'),
              content: Text(confirmMessage!),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('No'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Yes'),
                ),
              ],
            ),
          );
          if (confirmed == true) {
            if (onBack != null) {
              onBack!();
            } else {
              Navigator.pop(context);
            }
          }
        } else {
          if (onBack != null) {
            onBack!();
          } else {
            Navigator.pop(context);
          }
        }
      },
    );
  }
}

/// A pair of cancel and confirm buttons for dialogs
class DialogActionButtons extends StatelessWidget {
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final String cancelText;
  final String confirmText;
  final bool isConfirmDanger;
  final bool isLoading;

  const DialogActionButtons({
    super.key,
    required this.onConfirm,
    this.onCancel,
    this.cancelText = 'Cancel',
    this.confirmText = 'Confirm',
    this.isConfirmDanger = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: onCancel ?? () => Navigator.pop(context),
          child: Text(cancelText),
        ),
        const SizedBox(width: 8),
        CustomButton(
          text: confirmText,
          onPressed: onConfirm,
          variant: isConfirmDanger ? ButtonVariant.danger : ButtonVariant.primary,
          size: ButtonSize.small,
          isLoading: isLoading,
        ),
      ],
    );
  }
}

/// A simple icon button with tooltip
class CustomIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final Color? color;
  final double size;

  const CustomIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: size),
      onPressed: onPressed,
      tooltip: tooltip,
      color: color ?? Colors.green,
    );
  }
}

/// A rounded action button with icon and label
class ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  const ActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? Colors.green,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

/// A quantity selector widget for cart items
class QuantitySelector extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;

  const QuantitySelector({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.remove, size: 20),
          onPressed: onDecrement,
          constraints: const BoxConstraints(),
          padding: EdgeInsets.zero,
        ),
        Container(
          width: 30,
          alignment: Alignment.center,
          child: Text(
            quantity.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add, size: 20),
          onPressed: onIncrement,
          constraints: const BoxConstraints(),
          padding: EdgeInsets.zero,
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.delete, size: 20, color: Colors.red),
          onPressed: onDelete,
          constraints: const BoxConstraints(),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }
}