import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const formBlue = Color(0xFF2857D9);
const formCanvas = Color(0xFFF5F8FF);
const formBorder = Color(0xFFDDE6F4);
const formInk = Color(0xFF142644);
const formMuted = Color(0xFF64748B);

class FormIcon extends StatelessWidget {
  final String name;
  const FormIcon(this.name, {super.key});
  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/icons/$name.svg');
}

class FormSection extends StatelessWidget {
  final String? title;
  final String? icon;
  final List<Widget> children;
  final Color backgroundColor;
  final Color borderColor;
  const FormSection({
    super.key,
    this.title,
    this.icon,
    required this.children,
    this.backgroundColor = Colors.white,
    this.borderColor = formBorder,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: backgroundColor,
      border: Border.all(color: borderColor),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        if (title != null)
          Row(
            spacing: 10,
            children: [
              if (icon != null) FormIcon(icon!),
              Expanded(
                child: Text(
                  title!,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: formInk,
                  ),
                ),
              ),
            ],
          ),
        ...children,
      ],
    ),
  );
}

class FieldLabel extends StatelessWidget {
  final String text;
  final Widget child;
  const FieldLabel(this.text, {super.key, required this.child});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(text, style: const TextStyle(fontSize: 12, color: formMuted)),
      child,
    ],
  );
}

InputDecoration formDecoration({
  String? hint,
  Widget? suffix,
  String? prefix,
}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: formMuted, fontSize: 14),
  prefixIcon: prefix == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(left: 12, right: 6),
          child: Center(
            widthFactor: 1,
            child: Text(
              prefix.trim(),
              style: const TextStyle(color: formInk, fontSize: 14),
            ),
          ),
        ),
  prefixIconConstraints: const BoxConstraints(minHeight: 48),
  suffixIcon: suffix == null ? null : Center(widthFactor: 1, child: suffix),
  filled: true,
  fillColor: formCanvas,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: formBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: formBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: formBlue),
  ),
);

class PickerField extends StatelessWidget {
  final String value;
  final String icon;
  final VoidCallback onTap;
  final String? errorText;
  const PickerField({
    super.key,
    required this.value,
    required this.icon,
    required this.onTap,
    this.errorText,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: InputDecorator(
      decoration: formDecoration(
        suffix: FormIcon(icon),
      ).copyWith(errorText: errorText),
      child: Text(value, style: const TextStyle(fontSize: 14, color: formInk)),
    ),
  );
}

class FormSheet extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const FormSheet({super.key, required this.title, required this.children});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Dismiss',
                onPressed: () => Navigator.pop(context),
                icon: const FormIcon('close'),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: formInk,
                  ),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    ),
  );
}

class FormButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const FormButton(this.label, {super.key, required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: formBlue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}
