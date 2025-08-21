import 'package:line_status/models/service.dart';

class AdminService {
  // Get all services
  Future<List<Service>> getAllServices() async {
    // TODO: Implement actual API call
    // This is a mock implementation
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    
    return [
      Service(
        id: 1,
        name: 'Consultation',
        description: 'General consultation service',
        averageTimePerToken: 15,
        isActive: true,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      Service(
        id: 2,
        name: 'Registration',
        description: 'New customer registration',
        averageTimePerToken: 10,
        isActive: true,
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
      ),
    ];
  }

  // Create a new service
  Future<Service> createService({
    required String name,
    String? description,
    int? estimatedTimeMinutes,
  }) async {
    // TODO: Implement actual API call
    // This is a mock implementation
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    
    return Service(
      id: DateTime.now().millisecondsSinceEpoch, // Generate a unique ID
      name: name,
      description: description,
      averageTimePerToken: estimatedTimeMinutes ?? 15, // Default to 15 minutes if not provided
      isActive: true,
      createdAt: DateTime.now(),
    );
  }

  // Update an existing service
  Future<Service> updateService({
    required int serviceId,
    required String name,
    String? description,
    int? estimatedTimeMinutes,
  }) async {
    // TODO: Implement actual API call
    // This is a mock implementation
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    
    return Service(
      id: serviceId,
      name: name,
      description: description,
      averageTimePerToken: estimatedTimeMinutes ?? 15,
      isActive: true,
      createdAt: DateTime.now().subtract(const Duration(days: 30)), // Assuming the service was created 30 days ago
    );
  }

  // Delete a service
  Future<void> deleteService(dynamic serviceId) async {
    // TODO: Implement actual API call
    // This is a mock implementation
    await Future.delayed(const Duration(seconds: 1)); // Simulate network delay
    
    // Convert serviceId to int if needed (for future implementation)
    // serviceId is String ? int.parse(serviceId) : serviceId;
    
    // In a real implementation, you would make an API call to delete the service
    return;
  }
}