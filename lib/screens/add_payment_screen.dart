import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/payment.dart';
import '../providers/database_providers.dart';

class AddPaymentScreen extends ConsumerStatefulWidget {
  final String? initialJobId;
  final Payment? payment;

  const AddPaymentScreen({super.key, this.initialJobId, this.payment});

  @override
  ConsumerState<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends ConsumerState<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _codeController = TextEditingController();
  
  String? _selectedJobId;
  String _selectedChannel = 'bank';
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedJobId = widget.payment?.jobId ?? widget.initialJobId;
    if (widget.payment != null) {
      _amountController.text = widget.payment!.amount.toString();
      _codeController.text = widget.payment!.transactionCode ?? '';
      _selectedChannel = widget.payment!.channel;
      _selectedDate = widget.payment!.paymentDate;
    }
  }

  Future<void> _save() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedJobId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a job')),
        );
        return;
      }
      
      setState(() => _isSaving = true);
      
      final payment = widget.payment?.copyWith(
        jobId: _selectedJobId!,
        amount: double.parse(_amountController.text.trim()),
        channel: _selectedChannel,
        transactionCode: _codeController.text.trim().isEmpty ? null : _codeController.text.trim(),
        paymentDate: _selectedDate,
      ) ?? Payment(
        jobId: _selectedJobId!,
        amount: double.parse(_amountController.text.trim()),
        channel: _selectedChannel,
        transactionCode: _codeController.text.trim().isEmpty ? null : _codeController.text.trim(),
        paymentDate: _selectedDate,
      );

      final db = ref.read(databaseServiceProvider);
      if (widget.payment != null) {
        await db.updatePayment(payment);
      } else {
        await db.createPayment(payment);
      }
      
      if (_selectedJobId != null) {
        ref.invalidate(paymentsProvider(_selectedJobId));
      }
      ref.invalidate(allJobsProvider);
      ref.invalidate(statsProvider);
      ref.invalidate(recentActivityProvider);
      ref.invalidate(clientStatsProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.payment != null ? 'Payment updated successfully' : 'Payment recorded successfully',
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
    final jobsAsync = ref.watch(allJobsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.payment != null ? 'Edit Payment' : 'Record Payment',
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
                'Payment Information',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.payment != null 
                    ? 'Update the details for this payment record'
                    : 'Log a payment received from your client',
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),
              if (widget.initialJobId == null) ...[
                jobsAsync.when(
                  data: (jobs) => DropdownButtonFormField<String>(
                    value: _selectedJobId,
                    decoration: const InputDecoration(
                      labelText: 'Select Job',
                      prefixIcon: Icon(Icons.work_rounded),
                    ),
                    hint: const Text('Choose a job'),
                    items: jobs.map((j) => DropdownMenuItem(
                      value: j.id,
                      child: Text(j.title, style: GoogleFonts.outfit()),
                    )).toList(),
                    onChanged: (val) => setState(() => _selectedJobId = val),
                    validator: (value) => value == null ? 'Please select a job' : null,
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (e, s) => Text('Error loading jobs: $e'),
                ),
                const SizedBox(height: 20),
              ],
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Payment Amount',
                  hintText: '0.00',
                  prefixIcon: Icon(Icons.payments_rounded),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Please enter amount';
                  if (double.tryParse(value) == null) return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _selectedChannel,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                  prefixIcon: Icon(Icons.account_balance_rounded),
                ),
                items: [
                  DropdownMenuItem(value: 'bank', child: Text('Bank Transfer', style: GoogleFonts.outfit())),
                  DropdownMenuItem(value: 'mobile', child: Text('Mobile Money', style: GoogleFonts.outfit())),
                  DropdownMenuItem(value: 'cash', child: Text('Cash Payment', style: GoogleFonts.outfit())),
                ],
                onChanged: (val) => setState(() => _selectedChannel = val!),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: 'Transaction Reference',
                  hintText: 'e.g. TXN123456 (Optional)',
                  prefixIcon: Icon(Icons.receipt_long_rounded),
                ),
              ),
              const SizedBox(height: 20),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) setState(() => _selectedDate = date);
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
                        Icons.calendar_today_rounded,
                        size: 20,
                        color: Theme.of(context).inputDecorationTheme.prefixIconColor,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Date',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('EEEE, MMMM dd, yyyy').format(_selectedDate),
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.arrow_drop_down_rounded, color: Colors.grey[400]),
                    ],
                  ),
                ),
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
                        widget.payment != null ? 'Update Payment Record' : 'Record Payment',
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
    _amountController.dispose();
    _codeController.dispose();
    super.dispose();
  }
}
