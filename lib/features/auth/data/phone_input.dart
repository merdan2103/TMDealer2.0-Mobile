import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const turkmenistanPhonePrefix = '+993';
const turkmenistanLocalPhoneLength = 8;

String? _compactPhone(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.isEmpty || !RegExp(r'^[0-9+()\-\s]+$').hasMatch(text)) return null;
  final compact = text.replaceAll(RegExp(r'[\s()\-]'), '');
  if (compact.startsWith('00')) return '+${compact.substring(2)}';
  return compact;
}

/// Returns the one canonical phone format used by the API, or null for invalid input.
String? normalizeTurkmenPhone(Object? value) {
  final compact = _compactPhone(value);
  if (compact == null) return null;
  var local = compact;
  if (compact.startsWith('+')) {
    if (!compact.startsWith(turkmenistanPhonePrefix)) return null;
    local = compact.substring(turkmenistanPhonePrefix.length);
  } else if (compact.startsWith('993')) {
    local = compact.substring(3);
  }
  if (!RegExp(r'^\d{8}$').hasMatch(local)) return null;
  return '$turkmenistanPhonePrefix$local';
}

String? localTurkmenPhone(Object? value) {
  final normalized = normalizeTurkmenPhone(value);
  if (normalized == null) return null;
  return normalized.substring(turkmenistanPhonePrefix.length);
}

class TurkmenPhoneField extends StatefulWidget {
  const TurkmenPhoneField({super.key, this.value = '', required this.onChanged, this.onInvalid, this.labelText});

  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback? onInvalid;
  final String? labelText;

  @override
  State<TurkmenPhoneField> createState() => _TurkmenPhoneFieldState();
}

class _TurkmenPhoneFieldState extends State<TurkmenPhoneField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: localTurkmenPhone(widget.value) ?? _localDigits(widget.value));
  }

  static String _localDigits(Object? value) {
    if (value is! String) return '';
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('993') && digits.length > 8) return digits.substring(3, 11);
    return digits.substring(0, digits.length.clamp(0, turkmenistanLocalPhoneLength).toInt());
  }

  @override
  void didUpdateWidget(covariant TurkmenPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final next = localTurkmenPhone(widget.value) ?? _localDigits(widget.value);
    if (next != _controller.text) {
      _controller.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: next.length));
    }
  }

  void _changed(String value) {
    if (!_allowedPhoneChars(value)) {
      widget.onInvalid?.call();
      return;
    }
    final normalized = normalizeTurkmenPhone(value);
    final hasCountryPrefix = _hasCountryPrefix(value);
    if (hasCountryPrefix && normalized == null) {
      widget.onInvalid?.call();
      return;
    }
    final local = normalized?.substring(turkmenistanPhonePrefix.length) ?? _localDigits(value);
    if (local != value) {
      _controller.value = TextEditingValue(text: local, selection: TextSelection.collapsed(offset: local.length));
    }
    final canonical = local.length == turkmenistanLocalPhoneLength ? '$turkmenistanPhonePrefix$local' : '';
    widget.onChanged(canonical);
  }

  void _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || data?.text == null) return;
    final source = data!.text!;
    if (!_allowedPhoneChars(source)) {
      widget.onInvalid?.call();
      return;
    }
    final normalized = localTurkmenPhone(source);
    if (normalized == null && _hasCountryPrefix(source)) {
      widget.onInvalid?.call();
      return;
    }
    final local = normalized ?? _localDigits(source);
    if (local.isEmpty) {
      widget.onInvalid?.call();
      return;
    }
    _controller.value = TextEditingValue(text: local, selection: TextSelection.collapsed(offset: local.length));
    _changed(local);
  }

  static bool _hasCountryPrefix(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return value.trim().startsWith('+') || value.trim().startsWith('00') || digits.startsWith('993') || (digits.length > turkmenistanLocalPhoneLength && digits.startsWith('99'));
  }

  static bool _allowedPhoneChars(String value) => RegExp(r'^[0-9+()\-\s]*$').hasMatch(value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _controller,
        keyboardType: TextInputType.phone,
        decoration: InputDecoration(labelText: widget.labelText, prefixText: '$turkmenistanPhonePrefix ', counterText: ''),
        onChanged: _changed,
        onTap: () {
          if (_controller.selection.baseOffset < 0 || _controller.selection.baseOffset > _controller.text.length) {
            _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
          }
        },
        onEditingComplete: () {},
        contextMenuBuilder: (context, editableTextState) => AdaptiveTextSelectionToolbar.buttonItems(
          anchors: editableTextState.contextMenuAnchors,
          buttonItems: [
            ...editableTextState.contextMenuButtonItems,
            ContextMenuButtonItem(label: 'Paste phone', onPressed: () { editableTextState.hideToolbar(); _paste(); }),
          ],
        ),
      );
}
