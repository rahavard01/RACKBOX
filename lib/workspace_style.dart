import 'package:flutter/material.dart';

class WorkspaceStyle {
  WorkspaceStyle.of(BuildContext context) : theme = Theme.of(context);

  final ThemeData theme;
  static const radius = BorderRadius.all(Radius.circular(12));
  static const panelRadius = BorderRadius.all(Radius.circular(18));

  bool get dark => theme.brightness == Brightness.dark;
  Color get surface => dark ? const Color(0xff182230) : Colors.white;
  Color get border => dark ? const Color(0xff3b5068) : const Color(0xffc7d5e4);
  Color get selected => dark ? const Color(0xff8acbff) : const Color(0xff1268a8);
  Color get activeBorder => Color.lerp(border, selected, .45)!;
  Color get shadow => dark ? Colors.black54 : const Color(0x33536c88);

  RoundedRectangleBorder get menuShape => RoundedRectangleBorder(
    borderRadius: radius, side: BorderSide(color: border),
  );

  RoundedRectangleBorder get panelShape => RoundedRectangleBorder(
    borderRadius: panelRadius, side: BorderSide(color: border),
  );

  OutlineInputBorder outline(Color color) => OutlineInputBorder(
    borderRadius: radius, borderSide: BorderSide(color: color),
  );

  InputDecoration field(String label, {Widget? suffixIcon, String? errorText}) {
    final normal = outline(border);
    final error = outline(theme.colorScheme.error);
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: surface,
      border: normal,
      enabledBorder: normal,
      focusedBorder: outline(selected),
      errorBorder: error,
      focusedErrorBorder: error,
    );
  }
}
