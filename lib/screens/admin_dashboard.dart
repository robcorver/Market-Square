import 'package:flutter/material.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/user_model.dart';
import 'package:market_square/models/validation_status.dart';
import 'package:market_square/services/user_service.dart';
import 'package:market_square/services/real_user_service.dart';
import 'package:market_square/models/submission_outcome.dart';
import 'package:intl/intl.dart';
import 'package:market_square/widgets/confirm_dialog.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  // Define State Objects
  bool isLoading = true;
  String? onScreenMessage;
  final UserService userService = RealUserService();
  List<RegistrationReviewModel> registrationsList = [];

  @override
  void initState() {
    super.initState();
    loadRegistrations();
  }

  // Generate on-screen message
  String messageFor(FetchOutcome outcome) {
    switch (outcome) {
      case FetchOutcome.success:
        return 'Requests retrieved successfully';

      case FetchOutcome.error:
        return 'Something went wrong on our side, try again later';
    }
  }

  String messageForRegistrationUpdates(SubmissionOutcome outcome) {
    switch (outcome) {
      case SubmissionOutcome.accepted:
        {
          return 'Request Updated Successfully';
        }
      case SubmissionOutcome.invalid:
        {
          return 'Request Already Updated';
        }
      case SubmissionOutcome.error:
        {
          return 'Something went wrong on our side, try again later';
        }
    }
  }

  // Fetch all requests
  Future<void> loadRegistrations() async {
    setState(() {
      onScreenMessage = null;
      isLoading = true;
    });

    final allRegistrations = await userService.getRegistrations(
      ValidationStatus.pending,
    );

    if (!mounted) return;

    // Map allRequests to list of requests
    switch (allRegistrations.outcome) {
      case FetchOutcome.error:
        setState(() {
          onScreenMessage = messageFor(allRegistrations.outcome);
          isLoading = false;
        });

      case FetchOutcome.success:
        setState(() {
          registrationsList = allRegistrations.registrations;
          isLoading = false;
        });
    }
  }

  // Update Registration Request
  Future<void> updateRegistration(
    String id,
    ValidationStatus status,
    String title,
    String message,
  ) async {
    final confirmed = await confirmAction(context, title, message);

    if (!confirmed) return;

    if (!mounted) return;

    setState(() {
      isLoading = true;
      onScreenMessage = null;
    });

    final outcome = await userService.approveRejectRegistration(id, status);

    if (!mounted) return;

    await loadRegistrations();

    if (!mounted) return;

    setState(() {
      onScreenMessage = messageForRegistrationUpdates(outcome);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Administrator Dashboard')),
      body: SafeArea(
        minimum: EdgeInsets.all(8.0),
        child: Column(
          children: [
            if (onScreenMessage != null) Text('$onScreenMessage'),

            Text(
              'Pending Registration Requests',
              style: Theme.of(context).textTheme.headlineSmall,
            ),

            if ((isLoading == false) &&
                (onScreenMessage == null) &&
                (registrationsList.isEmpty))
              Text('No pending registration requests')
            else
              Expanded(
                child: ListView.separated(
                  itemCount: registrationsList.length,
                  itemBuilder: (context, index) {
                    final item = registrationsList[index];

                    return ListTile(
                      leading: (item.createdDate == null)
                          ? Text('-')
                          : Text(DateFormat.yMMMd().format(item.createdDate!)),
                      title: Text(
                        '${item.firstName != null ? '${item.firstName} ' : ''}${item.lastName}',
                      ),
                      isThreeLine: true,
                      subtitle: Text(
                        '${item.buildingName ?? '-'}, ${item.unitNumber ?? '-'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                            ),
                            tooltip: 'Approve',
                            onPressed: (isLoading == true
                                ? null
                                : () async {
                                    String title = 'Approve Registration';
                                    String message =
                                        'Are you sure you want to approve this registration, this cannot be undone';

                                    updateRegistration(
                                      item.id,
                                      ValidationStatus.approved,
                                      title,
                                      message,
                                    );
                                  }),
                          ),
                          IconButton(
                            icon: const Icon(Icons.block, color: Colors.red),
                            tooltip: 'Reject',
                            onPressed: (isLoading == true
                                ? null
                                : () async {
                                    String title = 'Reject Registration';
                                    String message =
                                        'Are you sure you want to reject this registration, this cannot be undone';

                                    updateRegistration(
                                      item.id,
                                      ValidationStatus.rejected,
                                      title,
                                      message,
                                    );
                                  }),
                          ),
                        ],
                      ),
                    );
                  },
                  separatorBuilder: (context, index) {
                    return const Divider(
                      height: 1,
                      thickness: 1,
                      indent: 16.0,
                      endIndent: 16.0,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
