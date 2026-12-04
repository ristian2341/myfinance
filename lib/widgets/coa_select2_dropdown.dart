import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';

class CoaSelect2Dropdown extends StatelessWidget {
  final Map<String, String> items;
  final String? selectedItem;
  final ValueChanged<String?> onChanged;
  final String label;
  final String hint;
  final EdgeInsetsGeometry? contentPadding;
  final bool showClearButton;
  final FocusNode? focusNode;
  final FocusNode? nextFocusNode;

  const CoaSelect2Dropdown({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onChanged,
    this.label = 'Akun COA',
    this.hint = 'Pilih Akun...',
    this.contentPadding,
    this.showClearButton = false,
    this.focusNode,
    this.nextFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    final String? validSelected =
        (selectedItem != null && items.containsKey(selectedItem))
            ? selectedItem
            : null;

    return DropdownSearch<String>(
      items: (filter, _) {
        final f = filter.trim().toLowerCase();
        if (f.isEmpty) {
          return items.keys.toList();
        }
        return items.entries
            .where((e) {
              final val = e.value.toLowerCase();
              final key = e.key.toLowerCase();
              return val.contains(f) || key.contains(f);
            })
            .map((e) => e.key)
            .toList();
      },
      itemAsString: (key) => items[key] ?? key,
      selectedItem: validSelected,
      onChanged: (val) {
        onChanged(val);
        if (nextFocusNode != null) {
          nextFocusNode!.requestFocus();
        }
      },
      dropdownBuilder: (context, itemKey) {
        if (itemKey == null || !items.containsKey(itemKey)) {
          return Text(
            hint,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
            overflow: TextOverflow.ellipsis,
          );
        }
        final text = items[itemKey] ?? itemKey;
        return Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        );
      },
      decoratorProps: DropDownDecoratorProps(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          filled: true,
          fillColor: const Color(0xFF1E1E24),
          isDense: true,
          contentPadding: contentPadding ??
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Colors.indigoAccent, width: 1.5),
          ),
        ),
      ),
      popupProps: PopupProps.menu(
        showSearchBox: true,
        searchFieldProps: TextFieldProps(
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Ketik kode / nama akun (cth: 11, 4, kas)...',
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
            prefixIcon: const Icon(Icons.search, color: Colors.cyanAccent, size: 18),
            filled: true,
            fillColor: const Color(0xFF1E1E24),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.white24),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: const BorderSide(color: Colors.cyanAccent, width: 1.5),
            ),
          ),
        ),
        menuProps: MenuProps(
          backgroundColor: const Color(0xFF2C2C34),
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Colors.white24, width: 1),
          ),
        ),
        fit: FlexFit.loose,
        constraints: const BoxConstraints(maxHeight: 320),
        itemBuilder: (context, itemKey, isDisabled, isSelected) {
          final label = items[itemKey] ?? itemKey;
          final hasDash = label.contains(' - ');
          final code = hasDash ? label.split(' - ').first : '';
          final name = hasDash ? label.substring(code.length + 3) : label;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF3F3F4C)
                  : Colors.transparent,
              border: const Border(
                bottom: BorderSide(color: Colors.white10, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                if (code.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E24),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        color: Color(0xFFD4AF37),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check, color: Colors.greenAccent, size: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}
