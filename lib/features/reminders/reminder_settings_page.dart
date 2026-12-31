import 'package:flutter/material.dart';

import '../../core/widgets/app_widgets.dart';
import '../../core/notifications/notification_service.dart';

class ReminderSettingsPage extends StatefulWidget {
  const ReminderSettingsPage({super.key});

  @override
  State<ReminderSettingsPage> createState()=>_ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends State<ReminderSettingsPage> {
  final service=NotificationService.instance;
  bool loading=true;
  bool permission=false;
  bool studyEnabled=false;
  bool deadlineEnabled=false;
  bool habitEnabled=false;
  TimeOfDay habitTime=const TimeOfDay(hour:19,minute:0);

  @override
  void initState(){super.initState();load();}

  Future<void> load() async {
    try{
      await service.initialize();
      final values=await Future.wait<String?>([
        service.readSetting('study_reminders_enabled'),
        service.readSetting('deadline_reminders_enabled'),
        service.readSetting('habit_reminder_enabled'),
        service.readSetting('habit_reminder_hour'),
        service.readSetting('habit_reminder_minute'),
      ]);
      final granted=await service.notificationsEnabled();
      if(!mounted)return;
      setState((){
        studyEnabled=values[0]=='true';
        deadlineEnabled=values[1]=='true';
        habitEnabled=values[2]=='true';
        habitTime=TimeOfDay(
          hour:(int.tryParse(values[3]??'19')??19).clamp(0,23).toInt(),
          minute:(int.tryParse(values[4]??'0')??0).clamp(0,59).toInt(),
        );
        permission=granted;
        loading=false;
      });
      if(granted)await service.syncAll();
    }catch(e){
      if(!mounted)return;
      setState(()=>loading=false);
      showError('Could not load reminder settings: $e');
    }
  }

  void showError(String message){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
  }

  Future<bool> ensurePermission() async {
    if(permission)return true;
    try{
      final granted=await service.requestPermission();
      if(!mounted)return granted;
      setState(()=>permission=granted);
      if(!granted)showError('Notifications are not enabled. Allow Self Impromptu in Android Settings to use reminders.');
      return granted;
    }catch(e){
      showError('Could not request notification permission: $e');
      return false;
    }
  }

  Future<void> setReminder(String key,bool value,void Function() update) async {
    if(value&&!await ensurePermission())return;
    try{
      await service.saveSetting(key,value.toString());
      if(!mounted)return;
      setState(update);
      await service.syncAll();
      showError(value?'Reminder enabled.':'Reminder disabled.');
    }catch(e){showError('Could not update reminder: $e');}
  }

  Future<void> chooseHabitTime() async {
    final value=await showTimePicker(context:context,initialTime:habitTime);
    if(value==null)return;
    try{
      await service.saveSetting('habit_reminder_hour',value.hour.toString());
      await service.saveSetting('habit_reminder_minute',value.minute.toString());
      if(!mounted)return;
      setState(()=>habitTime=value);
      await service.syncDailyHabitReminder();
    }catch(e){showError('Could not save reminder time: $e');}
  }

  Future<void> testNotification() async {
    if(!await ensurePermission())return;
    try{
      await service.showTestNotification();
      showError('Test notification sent.');
    }catch(e){showError('Test notification failed: $e');}
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reminders')),
        body: const AppLoadingState(message: 'Loading reminder settings…'),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          const AppPageHeader(
            eyebrow: 'STAY ON TRACK',
            title: 'Notification schedule',
            subtitle: 'Choose which events should prompt you during the day.',
            icon: Icons.notifications_active_rounded,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    permission
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: permission
                        ? Theme.of(context).colorScheme.tertiary
                        : Theme.of(context).colorScheme.error,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          permission
                              ? 'Notifications are allowed'
                              : 'Notification permission required',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          permission
                              ? 'Android can display Self Impromptu reminders.'
                              : 'Allow notification access before enabling reminders.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (permission)
                    const AppStatusChip(label: 'Allowed', status: 'completed')
                  else
                    TextButton(
                      onPressed: ensurePermission,
                      child: const Text('Allow'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const AppSectionHeader(
            title: 'Study',
            subtitle: 'Prepare for scheduled learning sessions',
          ),
          Card(
            child: SwitchListTile(
              value: studyEnabled,
              onChanged: (v) => setReminder(
                'study_reminders_enabled', v, () => studyEnabled = v,
              ),
              title: const Text('Study session reminders'),
              subtitle: const Text(
                'Notify 10 minutes before each scheduled study session.',
              ),
            ),
          ),
          const SizedBox(height: 14),
          const AppSectionHeader(
            title: 'Projects',
            subtitle: 'Keep unfinished work visible',
          ),
          Card(
            child: SwitchListTile(
              value: deadlineEnabled,
              onChanged: (v) => setReminder(
                'deadline_reminders_enabled', v, () => deadlineEnabled = v,
              ),
              title: const Text('Task deadline reminders'),
              subtitle: const Text(
                'Notify at 9:00 AM on the due date while the task is unfinished.',
              ),
            ),
          ),
          const SizedBox(height: 14),
          const AppSectionHeader(
            title: 'Habits',
            subtitle: 'Create a regular check-in routine',
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: habitEnabled,
                  onChanged: (v) => setReminder(
                    'habit_reminder_enabled', v, () => habitEnabled = v,
                  ),
                  title: const Text('Daily habit check-in'),
                  subtitle: const Text(
                    'A recurring reminder to record your daily habits.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.schedule_rounded),
                  title: const Text('Reminder time'),
                  subtitle: Text(habitTime.format(context)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: chooseHabitTime,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: testNotification,
            icon: const Icon(Icons.notifications_outlined),
            label: const Text('Send test notification'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppStatusChip(label: 'Delivery note', status: 'active'),
                  const SizedBox(height: 8),
                  Text(
                    'Reminders use Android inexact scheduling to avoid requesting special exact-alarm access. Android may delay delivery during battery saving or device idle periods. Allow background activity for Self Impromptu if reminders are not delivered reliably.',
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
