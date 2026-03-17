import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/job.dart';
import '../providers/database_providers.dart';

class AddJobScreen extends ConsumerStatefulWidget {
  final String? initialClientId;
  final Job? job;

  const AddJobScreen({super.key, this.initialClientId, this.job});

  @override
  ConsumerState<AddJobScreen> createState() => _AddJobScreenState();
}

class _AddJobScreenState extends ConsumerState<AddJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _feeController = TextEditingController();
  final _notesController = TextEditingController();
  
  String? _selectedClientId;
  DateTime? _selectedDueDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedClientId = widget.job?.clientId ?? widget.initialClientId;
    if (widget.job != null) {
      _titleController.text = widget.job!.title;
      _feeController.text = widget.job!.totalFee.toString();
      _notesController.text = widget.job!.notes ?? '';
      _selectedDueDate = widget.job!.dueDate;
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedClientId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a client')),
        );
        return;
      }
      
      setState(() => _isSaving = true);
      
      final job = widget.job?.copyWith(
        clientId: _selectedClientId!,
        title: _titleController.text.trim(),
        totalFee: double.parse(_feeController.text.trim()),
        dueDate: _selectedDueDate,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      ) ?? Job(
        clientId: _selectedClientId!,
        title: _titleController.text.trim(),
        totalFee: double.parse(_feeController.text.trim()),
        dueDate: _selectedDueDate,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      final db = ref.read(databaseServiceProvider);
      if (widget.job != null) {
        await db.updateJob(job);
      } else {
        await db.createJob(job);
      }
      
      ref.invalidate(allJobsProvider);
      ref.invalidate(jobsProvider(_selectedClientId));
      ref.invalidate(statsProvider);
      ref.invalidate(recentActivityProvider);
      ref.invalidate(clientStatsProvider);
      ref.invalidate(overdueJobsProvider);
      if (widget.job != null) {
        ref.invalidate(jobProvider(widget.job!.id));
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.job != null ? 'Job updated successfully' : 'Job logged successfully',
              style: GoogleFonts.outfit(),
            ),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(clientsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.job != null ? 'Edit Service Job' : 'New Service Job',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Job Details',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.job != null 
                    ? 'Update the details for this service job'
                    : 'Log a new service request or project',
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),
              if (widget.initialClientId == null) ...[
                clientsAsync.when(
                  data: (clients) => DropdownButtonFormField<String>(
                    value: _selectedClientId,
                    decoration: const InputDecoration(
                      labelText: 'Select Client',
                      prefixIcon: Icon(Icons.person_rounded),
                    ),
                    hint: const Text('Choose a client'),
                    items: clients.map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name, style: GoogleFonts.outfit()),
                    )).toList(),
                    onChanged: (val) => setState(() => _selectedClientId = val),
                    validator: (value) => value == null ? 'Please select a client' : null,
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (e, s) => Text('Error loading clients: $e'),
                ),
                const SizedBox(height: 20),
              ],
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Job or Service Title',
                  hintText: 'e.g. Website Development',
                  prefixIcon: Icon(Icons.assignment_rounded),
                ),
                validator: (value) => value == null || value.isEmpty ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _feeController,
                decoration: const InputDecoration(
                  labelText: 'Total Agreed Fee',
                  hintText: '0.00',
                  prefixIcon: Icon(Icons.payments_rounded),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Please enter fee';
                  if (double.tryParse(value) == null) return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) setState(() => _selectedDueDate = date);
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Theme.of(context).inputDecorationTheme.fillColor,
                    border: Border.all(
                      color: isDark 
                          ? const Color(0xFF334155)
                          : const Color(0xFFE5E7EB),
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_rounded,
                        size: 20,
                        color: Theme.of(context).inputDecorationTheme.prefixIconColor,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Due Date (Optional)',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _selectedDueDate != null
                                  ? DateFormat('EEEE, MMMM dd, yyyy').format(_selectedDueDate!)
                                  : 'No due date set',
                              style: GoogleFonts.outfit(
                                fontWeight: _selectedDueDate != null ? FontWeight.w600 : FontWeight.normal,
                                fontSize: 14,
                                color: _selectedDueDate != null ? null : Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_selectedDueDate != null)
                        IconButton(
                          icon: Icon(Icons.clear_rounded, color: Colors.grey[400], size: 20),
                          onPressed: () => setState(() => _selectedDueDate = null),
                        )
                      else
                        Icon(Icons.arrow_drop_down_rounded, color: Colors.grey[400]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Add any additional details about this job...',
                  prefixIcon: Icon(Icons.notes_rounded),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                textInputAction: TextInputAction.newline,
              ),
              const SizedBox(height: 48),
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 8,
                  shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        widget.job != null ? 'Update Job Record' : 'Create Job Record',
                        style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _feeController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
