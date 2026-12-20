/// Bundled artwork keyed by the existing achievement IDs.
/// Names and tiers always come from BadgeCatalog, never image filenames.
abstract final class BadgeArtworkCatalog {
  static const fallbackAsset = 'assets/images/badges/locked.png';

  static const assetsByBadgeId = <String, String>{
    'streak_first_snap': 'assets/images/badges/streak_first_snap.webp',
    'streak_back_tomorrow': 'assets/images/badges/streak_back_tomorrow.webp',
    'streak_three_day_scrapper':
        'assets/images/badges/streak_three_day_scrapper.webp',
    'streak_one_week_warrior':
        'assets/images/badges/streak_one_week_warrior.webp',
    'streak_two_week_grind': 'assets/images/badges/streak_two_week_grind.webp',
    'streak_built_different':
        'assets/images/badges/streak_built_different.webp',
    'streak_season_discipline':
        'assets/images/badges/streak_season_discipline.webp',
    'streak_no_days_off': 'assets/images/badges/streak_no_days_off.webp',
    'shot_25': 'assets/images/badges/shot_25.webp',
    'shot_100': 'assets/images/badges/shot_100.webp',
    'shot_250': 'assets/images/badges/shot_250.webp',
    'shot_500': 'assets/images/badges/shot_500.webp',
    'shot_1000': 'assets/images/badges/shot_1000.webp',
    'shot_5000': 'assets/images/badges/shot_5000.webp',
    'sprawl_25': 'assets/images/badges/sprawl_25.webp',
    'sprawl_100': 'assets/images/badges/sprawl_100.webp',
    'sprawl_250': 'assets/images/badges/sprawl_250.webp',
    'sprawl_500': 'assets/images/badges/sprawl_500.webp',
    'sprawl_1000': 'assets/images/badges/sprawl_1000.webp',
    'sprawl_5000': 'assets/images/badges/sprawl_5000.webp',
    'stance_5m': 'assets/images/badges/stance_5m.webp',
    'stance_15m': 'assets/images/badges/stance_15m.webp',
    'stance_30m': 'assets/images/badges/stance_30m.webp',
    'stance_60m': 'assets/images/badges/stance_60m.webp',
    'stance_180m': 'assets/images/badges/stance_180m.webp',
    'stance_500m': 'assets/images/badges/stance_500m.webp',
    'stance_60_survivor': 'assets/images/badges/stance_60_survivor.webp',
    'stance_deep_water': 'assets/images/badges/stance_deep_water.webp',
    'fake_25': 'assets/images/badges/fake_25.webp',
    'fake_100': 'assets/images/badges/fake_100.webp',
    'fake_250': 'assets/images/badges/fake_250.webp',
    'fake_500': 'assets/images/badges/fake_500.webp',
    'fake_1000': 'assets/images/badges/fake_1000.webp',
    'fake_5000': 'assets/images/badges/fake_5000.webp',
    'down_block_25': 'assets/images/badges/down_block_25.webp',
    'down_block_100': 'assets/images/badges/down_block_100.webp',
    'down_block_250': 'assets/images/badges/down_block_250.webp',
    'down_block_500': 'assets/images/badges/down_block_500.webp',
    'down_block_1000': 'assets/images/badges/down_block_1000.webp',
    'down_block_5000': 'assets/images/badges/down_block_5000.webp',
    'circle_25': 'assets/images/badges/circle_25.webp',
    'circle_100': 'assets/images/badges/circle_100.webp',
    'circle_250': 'assets/images/badges/circle_250.webp',
    'circle_500': 'assets/images/badges/circle_500.webp',
    'circle_1000': 'assets/images/badges/circle_1000.webp',
    'circle_5000': 'assets/images/badges/circle_5000.webp',
    'snap_down_25': 'assets/images/badges/snap_down_25.webp',
    'snap_down_100': 'assets/images/badges/snap_down_100.webp',
    'snap_down_250': 'assets/images/badges/snap_down_250.webp',
    'snap_down_500': 'assets/images/badges/snap_down_500.webp',
    'snap_down_1000': 'assets/images/badges/snap_down_1000.webp',
    'snap_down_5000': 'assets/images/badges/snap_down_5000.webp',
    'hand_fight_5m': 'assets/images/badges/hand_fight_5m.webp',
    'hand_fight_15m': 'assets/images/badges/hand_fight_15m.webp',
    'hand_fight_30m': 'assets/images/badges/hand_fight_30m.webp',
    'hand_fight_60m': 'assets/images/badges/hand_fight_60m.webp',
    'hand_fight_180m': 'assets/images/badges/hand_fight_180m.webp',
    'hand_fight_500m': 'assets/images/badges/hand_fight_500m.webp',
    'hand_fight_60_survivor':
        'assets/images/badges/hand_fight_60_survivor.webp',
    'level_change_25': 'assets/images/badges/level_change_25.webp',
    'level_change_100': 'assets/images/badges/level_change_100.webp',
    'level_change_250': 'assets/images/badges/level_change_250.webp',
    'level_change_500': 'assets/images/badges/level_change_500.webp',
    'level_change_1000': 'assets/images/badges/level_change_1000.webp',
    'level_change_5000': 'assets/images/badges/level_change_5000.webp',
    'high_knees_5m': 'assets/images/badges/high_knees_5m.webp',
    'high_knees_15m': 'assets/images/badges/high_knees_15m.webp',
    'high_knees_60m': 'assets/images/badges/high_knees_60m.webp',
    'high_knees_180m': 'assets/images/badges/high_knees_180m.webp',
    'high_knees_500m': 'assets/images/badges/high_knees_500m.webp',
    'high_knees_60_burner': 'assets/images/badges/high_knees_60_burner.webp',
    'foot_fire_5m': 'assets/images/badges/foot_fire_5m.webp',
    'foot_fire_15m': 'assets/images/badges/foot_fire_15m.webp',
    'foot_fire_30m': 'assets/images/badges/foot_fire_30m.webp',
    'foot_fire_60m': 'assets/images/badges/foot_fire_60m.webp',
    'foot_fire_180m': 'assets/images/badges/foot_fire_180m.webp',
    'foot_fire_500m': 'assets/images/badges/foot_fire_500m.webp',
    'foot_fire_60_firestorm':
        'assets/images/badges/foot_fire_60_firestorm.webp',
    'grind_first_drill': 'assets/images/badges/grind_first_drill.webp',
    'grind_ten_toes_down': 'assets/images/badges/grind_ten_toes_down.webp',
    'grind_mat_rat': 'assets/images/badges/grind_mat_rat.webp',
    'grind_practice_room_regular':
        'assets/images/badges/grind_practice_room_regular.webp',
    'grind_basement_grinder':
        'assets/images/badges/grind_basement_grinder.webp',
    'grind_everyday_wrestler':
        'assets/images/badges/grind_everyday_wrestler.webp',
    'grind_legendary_worker':
        'assets/images/badges/grind_legendary_worker.webp',
    'grind_first_minute': 'assets/images/badges/grind_first_minute.webp',
    'grind_one_hour_worker': 'assets/images/badges/grind_one_hour_worker.webp',
    'grind_five_hour_grinder':
        'assets/images/badges/grind_five_hour_grinder.webp',
    'grind_ten_hour_tough_guy':
        'assets/images/badges/grind_ten_hour_tough_guy.webp',
    'grind_hundred_hour_legend':
        'assets/images/badges/grind_hundred_hour_legend.webp',
    'difficulty_turn_it_up': 'assets/images/badges/difficulty_turn_it_up.webp',
    'difficulty_no_breather':
        'assets/images/badges/difficulty_no_breather.webp',
    'difficulty_chaos_drill':
        'assets/images/badges/difficulty_chaos_drill.webp',
    'difficulty_hard_mode_habit':
        'assets/images/badges/difficulty_hard_mode_habit.webp',
    'difficulty_built_for_overtime':
        'assets/images/badges/difficulty_built_for_overtime.webp',
    'overtime_bonus': 'assets/images/badges/overtime_bonus.webp',
    'overtime_sudden_victory_badge':
        'assets/images/badges/overtime_sudden_victory_badge.webp',
    'overtime_refused_to_quit':
        'assets/images/badges/overtime_refused_to_quit.webp',
    'overtime_state_finals_gas_tank':
        'assets/images/badges/overtime_state_finals_gas_tank.webp',
    'overtime_one_more_period':
        'assets/images/badges/overtime_one_more_period.webp',
    'combo_complete_wrestler':
        'assets/images/badges/combo_complete_wrestler.webp',
    'combo_offense_defense': 'assets/images/badges/combo_offense_defense.webp',
    'combo_motion_creates_attacks':
        'assets/images/badges/combo_motion_creates_attacks.webp',
    'combo_defense_first': 'assets/images/badges/combo_defense_first.webp',
    'combo_heavy_hands_session':
        'assets/images/badges/combo_heavy_hands_session.webp',
    'season_preseason_started':
        'assets/images/badges/season_preseason_started.webp',
    'season_on_the_clock': 'assets/images/badges/season_on_the_clock.webp',
    'season_on_pace': 'assets/images/badges/season_on_pace.webp',
    'season_ahead_of_pace': 'assets/images/badges/season_ahead_of_pace.webp',
    'season_final_week_grinder':
        'assets/images/badges/season_final_week_grinder.webp',
    'season_state_ready': 'assets/images/badges/season_state_ready.webp',
    'social_first_share': 'assets/images/badges/social_first_share.webp',
    'social_first_relay': 'assets/images/badges/social_first_relay.webp',
    'social_relay_3': 'assets/images/badges/social_relay_3.webp',
    'social_relay_7': 'assets/images/badges/social_relay_7.webp',
    'social_friend_finisher':
        'assets/images/badges/social_friend_finisher.webp',
    'social_friend_streak_3':
        'assets/images/badges/social_friend_streak_3.webp',
    'social_friend_streak_7':
        'assets/images/badges/social_friend_streak_7.webp',
    'social_partner_2': 'assets/images/badges/social_partner_2.webp',
    'social_partner_5': 'assets/images/badges/social_partner_5.webp',
    'social_crew_1': 'assets/images/badges/social_crew_1.webp',
    'social_crew_3': 'assets/images/badges/social_crew_3.webp',
    'social_century': 'assets/images/badges/social_century.webp',
    'secret_still_showed_up':
        'assets/images/badges/secret_still_showed_up.webp',
    'secret_comeback_kid': 'assets/images/badges/secret_comeback_kid.webp',
    'secret_couldve_quit': 'assets/images/badges/secret_couldve_quit.webp',
    'secret_no_pause_monster':
        'assets/images/badges/secret_no_pause_monster.webp',
    'secret_just_one_more': 'assets/images/badges/secret_just_one_more.webp',
    'secret_double_session': 'assets/images/badges/secret_double_session.webp',
    'secret_triple_threat': 'assets/images/badges/secret_triple_threat.webp',
    'secret_the_hard_way': 'assets/images/badges/secret_the_hard_way.webp',
    'secret_short_but_sharp':
        'assets/images/badges/secret_short_but_sharp.webp',
    'secret_empty_the_tank': 'assets/images/badges/secret_empty_the_tank.webp',
    'premium_custom_coach': 'assets/images/badges/premium_custom_coach.webp',
    'premium_voice_of_the_room':
        'assets/images/badges/premium_voice_of_the_room.webp',
    'premium_built_my_drill':
        'assets/images/badges/premium_built_my_drill.webp',
    'premium_my_own_coach': 'assets/images/badges/premium_my_own_coach.webp',
    'premium_no_watermark_club':
        'assets/images/badges/premium_no_watermark_club.webp',
    'premium_season_pass_activated':
        'assets/images/badges/premium_season_pass_activated.webp',
    'premium_tournament_prep_mode':
        'assets/images/badges/premium_tournament_prep_mode.webp',
    'premium_full_season_grinder':
        'assets/images/badges/premium_full_season_grinder.webp',
  };
}
