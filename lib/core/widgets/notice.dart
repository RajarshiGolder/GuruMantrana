import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

OverlayEntry? _entry;
Timer? _timer;

/// A red line at the top of the screen. Unlike a snack bar it is also
/// readable while a dialog is open. One at a time; tap to close.
/// Warnings about the form fit on one line; [lines] allows longer errors.
void showWarning(BuildContext context, String message, {int lines = 1}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  hideWarning();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      top: MediaQuery.paddingOf(context).top + 16,
      left: 16,
      right: 16,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: hideWarning,
            child: Semantics(
              liveRegion: true,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 640),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.red.shade700,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 4))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.white, size: 18),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        message,
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _entry = entry;
  overlay.insert(entry);
  _timer = Timer(Duration(seconds: lines > 1 ? 6 : 4), hideWarning);
}

/// An error from saving or loading; it may need more than one line.
void showProblem(BuildContext context, String message) =>
    showWarning(context, message.replaceFirst('Exception: ', '').replaceFirst('Bad state: ', ''), lines: 3);

void hideWarning() {
  _timer?.cancel();
  _timer = null;
  _entry?.remove();
  _entry = null;
}

/// Shows the first problem as a warning line. Returns true when there is one.
bool warnFirst(BuildContext context, Iterable<String?> problems) {
  for (final p in problems) {
    if (p != null) {
      showWarning(context, p);
      return true;
    }
  }
  return false;
}

/// The warning for a form whose boxes already show their own message.
const formIncomplete = 'Please check the boxes marked in red.';
