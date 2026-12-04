import 'package:flutter/material.dart';
import 'package:market_square/models/fetch_outcome.dart';
import 'package:market_square/models/request_model.dart';
import 'package:market_square/services/request_service.dart';
import 'package:market_square/services/real_request_service.dart';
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
  final RequestService requestService = RealRequestService();
  List<RequestModel> requestsList = [];

  @override
  void initState() {
    super.initState();
    loadRequests();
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

  String messageForRequestUpdates(SubmissionOutcome outcome) {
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
  Future <void> loadRequests() async {
    setState(() {
      onScreenMessage = null;
      isLoading = true;
    });

    final allRequests = await requestService.getRequests(
      status: RequestStatus.pending,
      type: RequestType.registration,
    );

    if (!mounted) return;

    // Map allRequests to list of requests
    switch (allRequests.outcome) {
      case FetchOutcome.error:
        setState(() {
          onScreenMessage = messageFor(allRequests.outcome);
          isLoading = false;
        });

      case FetchOutcome.success:
        setState(() {
          requestsList = allRequests.requests;
          isLoading = false;
        });
    }
  }

  // Update Registration Request
  Future <void> updateRequest(String id, RequestStatus status, 
    String title, String message) async{

    final confirmed = await confirmAction(
      context, title,
      message);

    if (!confirmed) return;

    if (!mounted) return;

    setState(() {
      isLoading = true;
      onScreenMessage = null;
    });

    final outcome = await requestService
      .approveRejectRequest(
        id, status,
      );

    if (!mounted) return;

    await loadRequests();

    if (!mounted) return;

    setState(() {
      onScreenMessage = messageForRequestUpdates(outcome);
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
                (requestsList.isEmpty))
              Text('No pending registration requests')
            else
              Expanded(
                child: ListView.separated(
                  itemCount: requestsList.length,
                  itemBuilder: (context, index) {
                    final item = requestsList[index];

                    return ListTile(
                      leading: (item.createdDate == null)
                          ? Text('-')
                          : Text(DateFormat.yMMMd().format(item.createdDate!)),
                      title: Text(item.lastName),
                      isThreeLine: true,
                      subtitle: Text(
                        '${item.buildingName ?? '-'}, ${item.aptNumber ?? '-'}',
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
                            onPressed: (isLoading == true ? null
                                : () async {
                                  String title = 'Approve Request';
                                  String message = 'Are you sure you want to approve this request, this cannot be undone';
                                  
                                  updateRequest(item.id, RequestStatus.approved, title, message);
                                  }
                                ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.block, color: Colors.red),
                            tooltip: 'Reject',
                            onPressed: (isLoading == true ? null
                                : () async {
                                  String title = 'Reject Request';
                                  String message = 'Are you sure you want to reject this request, this cannot be undone';
                                  
                                  updateRequest(item.id, RequestStatus.rejected, title, message);
                                  }
                                ),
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
