import 'package:flutter/material.dart';

// Dialog Box for Confirming Actions
  Future<bool> confirmAction(BuildContext context, String title, String message) async {
    final confirmed = await showDialog<bool>(context: context, builder: ((context) => 
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Confirm'),
          ),
        ],
      )
    ),
    );
    return confirmed ?? false;
  }