import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_text.dart';
import '../../account/account_models.dart';
import '../../drill/providers.dart';
import '../social_providers.dart';
import '../team_repository.dart';

class TeamMembersScreen extends ConsumerStatefulWidget {
  const TeamMembersScreen({super.key});
  @override
  ConsumerState<TeamMembersScreen> createState() => _TeamMembersScreenState();
}

class _TeamMembersScreenState extends ConsumerState<TeamMembersScreen> {
  String? _busyUid;

  Future<void> _remove(TeamMember member) async {
    final isEs = ref.read(languageProvider) == 'es';
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(isEs
                  ? '¿Eliminar integrante?'
                  : context.tr('Remove team member?')),
              content: Text(isEs
                  ? 'Se eliminará a ${member.displayName} del equipo y perderá el Coach Mode del equipo. Necesitará tu permiso para volver a unirse.'
                  : context.tr(
                      '{0} will leave the team and lose team-provided Coach Mode. They will need your permission to rejoin.',
                      args: [member.displayName])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(isEs ? 'Cancelar' : context.tr('Cancel'))),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(isEs ? 'Eliminar' : context.tr('Remove'))),
              ],
            ));
    if (confirmed != true || !mounted) return;
    await _act(member.uid,
        () => ref.read(teamRepositoryProvider).removeMember(member.uid));
  }

  Future<void> _act(String uid, Future<void> Function() action) async {
    setState(() => _busyUid = uid);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(accountErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEs = ref.watch(languageProvider) == 'es';
    final owner =
        ref.watch(teamMembershipProvider).asData?.value?.isOwner == true;
    final roster = ref.watch(teamRosterProvider);
    final removed = ref.watch(removedTeamMembersProvider);
    return Scaffold(
      appBar: AppBar(
          title: Text(
              isEs ? 'Integrantes del equipo' : context.tr('Manage members'))),
      body: !owner
          ? Center(
              child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(isEs
                      ? 'Solo el creador del equipo puede administrar integrantes.'
                      : context
                          .tr('Only the team creator can manage members.'))))
          : roster.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                  child: TextButton.icon(
                      onPressed: () => ref.invalidate(teamRosterProvider),
                      icon: const Icon(Icons.refresh),
                      label: Text(isEs ? 'Reintentar' : context.tr('Retry')))),
              data: (members) => Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                        children: [
                          Text(
                              isEs
                                  ? 'Elimina integrantes para liberar plazas de la licencia.'
                                  : context.tr(
                                      'Remove wrestlers to free up licensed seats.'),
                              style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 12),
                          for (final member in members)
                            Card(
                                child: ListTile(
                              leading: const Icon(Icons.person_outline),
                              title: Text(member.displayName),
                              subtitle: member.role == 'owner'
                                  ? Text(isEs
                                      ? 'Creador del equipo'
                                      : context.tr('Team creator'))
                                  : null,
                              trailing: _busyUid == member.uid
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : member.role == 'owner'
                                      ? null
                                      : PopupMenuButton<String>(
                                          key: ValueKey(
                                              'team-member-menu-${member.uid}'),
                                          enabled: _busyUid == null,
                                          onSelected: (_) =>
                                              unawaited(_remove(member)),
                                          itemBuilder: (_) => [
                                            PopupMenuItem(
                                                value: 'remove',
                                                child: Text(isEs
                                                    ? 'Eliminar del equipo'
                                                    : context.tr(
                                                        'Remove from team')))
                                          ],
                                        ),
                            )),
                          if (removed.hasError)
                            TextButton(
                                onPressed: () =>
                                    ref.invalidate(removedTeamMembersProvider),
                                child: Text(isEs
                                    ? 'Reintentar integrantes eliminados'
                                    : context.tr('Retry removed members'))),
                          if (removed.asData?.value.isNotEmpty == true)
                            ExpansionTile(
                              title: Text(isEs
                                  ? 'Integrantes eliminados'
                                  : context.tr('Removed members')),
                              children: [
                                for (final member in removed.asData!.value)
                                  ListTile(
                                    title: Text(member.displayName),
                                    trailing: TextButton(
                                        onPressed: _busyUid != null
                                            ? null
                                            : () => unawaited(_act(
                                                member.uid,
                                                () => ref
                                                    .read(
                                                        teamRepositoryProvider)
                                                    .allowRejoin(member.uid))),
                                        child: Text(isEs
                                            ? 'Permitir regreso'
                                            : context.tr('Allow rejoin'))),
                                  )
                              ],
                            ),
                        ]),
                  )),
            ),
    );
  }
}
