import 'package:flutter/material.dart';

class RegisterSuccessScreen extends StatelessWidget {
  const RegisterSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Success')),
      body: SafeArea(
        minimum: EdgeInsets.all(8.0),
        child: Column(
          spacing: 15.0,
          children: [
            
            Icon(Icons.assignment_turned_in,
              size: 80,
              color: Theme.of(context).colorScheme.primary),
            
            Text('Account Created',
            style: Theme.of(context).textTheme.titleSmall),

            Text(
              "The property manager will review your application.\n\nOnce approved, you'll be able to use the app. In the meantime, you will receive an email to confirm your email address. Please follow the instructions in that email.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.secondary),              
            ),

            OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Back to Welcome Page'),
            ),

          ],
        ),
      ),
    );
  }
}
