import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/backup/backup_service.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState()=>_BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  final service=BackupService.instance;
  bool busy=false;

  void message(String value){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
  }

  Future<void> createBackup() async {
    if(busy)return;
    setState(()=>busy=true);
    try{
      final file=await service.createBackup();
      final result=await SharePlus.instance.share(ShareParams(
        title:'Self Impromptu backup',
        subject:'Offline Self Impromptu data backup',
        text:'Full backup of Self Impromptu data and imported PDF/EPUB files. Store it somewhere private.',
        files:[XFile(file.path,mimeType:'application/zip')],
      ));
      if(!mounted)return;
      if(result.status==ShareResultStatus.unavailable){
        message('Backup created at ${file.path}, but no app is available to share it.');
      }else{
        message('Backup archive created. Save a copy somewhere separate from this phone.');
      }
    }catch(e){
      message('Backup failed: $e');
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }

  Future<void> restoreBackup() async {
    if(busy)return;
    setState(()=>busy=true);
    try{
      final result=await FilePicker.platform.pickFiles(
        type:FileType.custom,
        allowedExtensions:['zip'],
        withData:false,
      );
      if(result==null||result.files.isEmpty)return;
      final path=result.files.single.path;
      if(path==null)throw StateError('Android did not provide a readable file path. Copy the backup to your phone storage and select it again.');
      final backup=File(path);
      final inspection=await service.inspectBackup(backup);
      if(!mounted)return;
      final approved=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Review backup before restoring'),
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Created: ${inspection.createdAt.toLocal()}'),
          const SizedBox(height:6),
          Text('Database format: v${inspection.databaseVersion}'),
          Text('Imported document files: ${inspection.libraryFileCount}'),
          Text('Expanded data size: ${inspection.sizeLabel}'),
          const SizedBox(height:12),
          const Text('Restoring replaces the current database and imported library files. The app will first create a safety backup of the current data.'),
          const SizedBox(height:8),
          const Text('Do not close the app or turn off the phone during restore.'),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Restore backup')),
        ],
      ));
      if(approved!=true)return;
      await service.restoreBackup(backup);
      if(!mounted)return;
      message('Restore completed. Close and reopen Self Impromptu to refresh every screen.');
    }catch(e){
      message('Restore was not completed: $e');
    }finally{
      if(mounted)setState(()=>busy=false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          const AppPageHeader(
            eyebrow: 'PROTECT YOUR DATA',
            title: 'Protect your data',
            subtitle: 'Create a recoverable copy or safely restore a previous archive.',
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(Icons.archive_outlined,
                            color: Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text('Create a full backup',
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Exports your SQLite data, settings, study records, habits, projects, goals, journal and imported PDF/EPUB files into one ZIP archive.',
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: busy ? null : createBackup,
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('Create and share backup'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(Icons.restore_rounded,
                            color: Theme.of(context).colorScheme.tertiary),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text('Restore from backup',
                            style: Theme.of(context).textTheme.titleMedium),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Choose a previously created Self Impromptu ZIP backup. The archive is validated before any current data is replaced.',
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: busy ? null : restoreBackup,
                    icon: const Icon(Icons.folder_open_outlined),
                    label: const Text('Choose backup file'),
                  ),
                ],
              ),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 14),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Text('Processing backup. Keep the app open.')),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppStatusChip(
                    label: 'Privacy warning',
                    status: 'overdue',
                  ),
                  const SizedBox(height: 9),
                  Text('Keep backup files private',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 5),
                  const Text(
                    'Backup ZIP files are not encrypted. They contain your personal records and imported documents. Store them in a private location and keep at least one copy outside this phone.',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Restoring an older backup runs supported SQLite migrations. A newer database format is rejected rather than overwriting your data.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
