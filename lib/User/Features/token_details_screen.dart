import 'package:flutter/material.dart';
import 'package:line_status/models/token.dart';
import 'package:line_status/services/token_service.dart';

class TokenDetailsScreen extends StatefulWidget {
  final String tokenId;

  const TokenDetailsScreen({super.key, required this.tokenId});

  @override
  State<TokenDetailsScreen> createState() => _TokenDetailsScreenState();
}

class _TokenDetailsScreenState extends State<TokenDetailsScreen> {
  final TokenService _tokenService = TokenService();
  bool _isLoading = true;
  Map<String, dynamic>? _tokenDetails;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTokenDetails();
  }

  Future<void> _loadTokenDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final details = await _tokenService.getTokenDetails(widget.tokenId);
      setState(() {
        _tokenDetails = details;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load token details: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Token Details'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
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
                        onPressed: _loadTokenDetails,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _buildTokenDetails(),
    );
  }

  Widget _buildTokenDetails() {
    final token = _tokenDetails!['token'] as Token;
    final service = _tokenDetails!['service'];
    final room = _tokenDetails!['room'];
    final stage = _tokenDetails!['stage'];
    final history = _tokenDetails!['history'] as List;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoCard(
            'Token Information',
            [
              'Token Number: ${token.tokenNumber}',
              'Status: ${token.status}',
              'Position: ${token.position}',
              'Estimated Time: ${token.estimatedTime} minutes',
              'Booking Date: ${_formatDate(token.bookingDate)}',
              'Created At: ${_formatDate(token.createdAt)}',
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoCard(
            'Service Information',
            [
              'Service: ${token.serviceName}',
              'Description: ${service.description ?? "No description"}',
              'Average Time: ${service.averageTimePerToken} minutes',
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoCard(
            'Current Location',
            [
              'Room: ${room.name}',
              'Stage: ${stage.name}',
              'Description: ${stage.description ?? "No description"}',
            ],
          ),
          if (history.isNotEmpty) ...[  
            const SizedBox(height: 16),
            const Text(
              'Token History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text('Action: ${item['action']}'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('From: ${item['from_status']} → To: ${item['to_status']}'),
                        Text('Time: ${_formatDate(DateTime.parse(item['timestamp'] ?? DateTime.now().toIso8601String()))}'),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, List<String> items) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(item),
                )),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute}';
  }
}