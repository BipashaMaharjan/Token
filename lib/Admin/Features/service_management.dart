import 'package:flutter/material.dart';
import 'package:line_status/services/admin_service.dart';
import 'package:line_status/models/service.dart';

class ServiceManagement extends StatefulWidget {
  const ServiceManagement({super.key});

  @override
  ServiceManagementState createState() => ServiceManagementState();
}

class ServiceManagementState extends State<ServiceManagement> {
  final AdminService _adminService = AdminService();
  List<Service> _services = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final services = await _adminService.getAllServices();
      setState(() {
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load services: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteService(String serviceId) async {
    try {
      await _adminService.deleteService(serviceId);
      // Store success message before awaiting
      const String successMessage = 'Service deleted successfully';
      await _loadServices();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      // Store error message before checking mounted state
      final String errorMessage = 'Error deleting service: $e';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }

  void _showAddEditServiceDialog([Service? service]) {
    final TextEditingController nameController = TextEditingController(text: service?.name ?? '');
    final TextEditingController descriptionController = TextEditingController(text: service?.description ?? '');
    final TextEditingController estimatedTimeController = TextEditingController(
        text: service?.averageTimePerToken.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(service == null ? 'Add Service' : 'Edit Service'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Service Name'),
              ),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              TextField(
                controller: estimatedTimeController,
                decoration: const InputDecoration(labelText: 'Average Time Per Token (minutes)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final description = descriptionController.text.trim();
              final estimatedTimeText = estimatedTimeController.text.trim();
              
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Service name is required')),
                );
                return;
              }
              
              int averageTime = 15; // Default value
              if (estimatedTimeText.isNotEmpty) {
                final parsedTime = int.tryParse(estimatedTimeText);
                if (parsedTime == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Average time must be a valid number')),
                  );
                  return;
                }
                averageTime = parsedTime;
              }
              
              // Store the success message before any async operations
              final String successMessage = service == null ? 'Service added successfully' : 'Service updated successfully';
              
              try {
                // Close the dialog before any async operations
                Navigator.of(context).pop();
                
                if (service == null) {
                  await _adminService.createService(
                    name: name,
                    description: description,
                    estimatedTimeMinutes: averageTime,
                  );
                } else {
                  await _adminService.updateService(
                    serviceId: service.id,
                    name: name,
                    description: description,
                    estimatedTimeMinutes: averageTime,
                  );
                }
                
                await _loadServices();
                
                // Use a local function to show the snackbar to avoid use_build_context_synchronously issues
                void showSuccessSnackbar() {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(successMessage)),
                  );
                }
                
                showSuccessSnackbar();
              } catch (e) {
                // Store error message before checking mounted state
                final String errorMessage = 'Error: $e';
                
                // Use a local function to show the error snackbar
                void showErrorSnackbar() {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(errorMessage)),
                  );
                }
                
                showErrorSnackbar();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _errorMessage!,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadServices,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: _services.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.business, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'No services found',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => _showAddEditServiceDialog(),
                    child: const Text('Add Service'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _services.length,
              itemBuilder: (context, index) {
                final service = _services[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(service.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(service.description ?? 'No description'),
                        Text(
                          'Average time per token: ${service.averageTimePerToken} minutes',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _showAddEditServiceDialog(service),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Confirm Delete'),
                                content: Text('Are you sure you want to delete ${service.name}?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      _deleteService(service.id.toString());
                                    },
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditServiceDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}