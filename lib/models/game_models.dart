import 'agent_archetype.dart';

enum TurnPhase { setup, agent, player }

enum AgentMood { calm, interested, annoyed, panicked, smug }

enum MessageTone { neutral, provoke, influence, taunt, nervous }

enum GamePhase { boot, playing, ended }

enum Difficulty { easy, normal, expert }

enum SocialTab { feed, explore, search, profile }

enum ChatContact { binome, agent }

enum PlayerJokerType { triplePlay, shieldProfile, passTurn }

enum AgentJokerType { hideReasoning, silent, timeDrain }

enum HackChoice { allow, block }

class PlayerProfile {
  PlayerProfile({
    this.firstName = 'Mathieu',
    this.avatarEmoji = '🕵️',
    this.totalScore = 0,
  });

  String firstName;
  String avatarEmoji;
  int totalScore;

  String get username => '@${firstName.toLowerCase().replaceAll(' ', '')}';

  PlayerProfile copyWith({String? firstName, String? avatarEmoji, int? totalScore}) {
    return PlayerProfile(
      firstName: firstName ?? this.firstName,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      totalScore: totalScore ?? this.totalScore,
    );
  }
}

class SocialProfile {
  SocialProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.bio,
    required this.avatarEmoji,
    required this.followers,
    required this.following,
    required this.tags,
    this.isVerified = false,
    this.investigated = false,
    this.eliminated = false,
    this.suspicionLevel = 0,
    this.inCurrentGame = false,
    this.storyThemeId,
  });

  final String id;
  String username;
  String displayName;
  String bio;
  String avatarEmoji;
  int followers;
  int following;
  List<String> tags;
  bool isVerified;
  bool investigated;
  bool eliminated;
  int suspicionLevel;
  bool inCurrentGame;
  String? storyThemeId;

  SocialProfile copyWith({
    String? username,
    String? displayName,
    String? bio,
    String? avatarEmoji,
    int? followers,
    int? following,
    List<String>? tags,
    bool? isVerified,
    bool? investigated,
    bool? eliminated,
    int? suspicionLevel,
    bool? inCurrentGame,
    String? storyThemeId,
  }) {
    return SocialProfile(
      id: id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatarEmoji: avatarEmoji ?? this.avatarEmoji,
      followers: followers ?? this.followers,
      following: following ?? this.following,
      tags: tags ?? List.from(this.tags),
      isVerified: isVerified ?? this.isVerified,
      investigated: investigated ?? this.investigated,
      eliminated: eliminated ?? this.eliminated,
      suspicionLevel: suspicionLevel ?? this.suspicionLevel,
      inCurrentGame: inCurrentGame ?? this.inCurrentGame,
      storyThemeId: storyThemeId ?? this.storyThemeId,
    );
  }
}

class SocialPost {
  SocialPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorEmoji,
    required this.content,
    required this.likes,
    required this.minutesAgo,
    this.isNew = false,
  });

  final String id;
  final String authorId;
  String authorName;
  String authorEmoji;
  String content;
  int likes;
  int minutesAgo;
  bool isNew;
}

class StoryBubble {
  StoryBubble({
    required this.profileId,
    required this.username,
    required this.ringEmoji,
    required this.slides,
    required this.themeId,
    required this.themeLabel,
    required this.themeEmoji,
    this.viewed = false,
  });

  final String profileId;
  String username;
  String ringEmoji;
  List<String> slides;
  String themeId;
  String themeLabel;
  String themeEmoji;
  bool viewed;
}

class ChatLine {
  ChatLine({
    required this.id,
    required this.contact,
    required this.text,
    required this.tone,
    this.hidden = false,
    this.corrupted = false,
    this.isBetrayal = false,
  });

  final String id;
  final ChatContact contact;
  final String text;
  final MessageTone tone;
  final bool hidden;
  /// Message faux / trahison / piratage.
  final bool corrupted;
  final bool isBetrayal;
}

class AgentProfile {
  const AgentProfile({required this.name, required this.emoji});

  final String name;
  final String emoji;
}

class GameWorld {
  GameWorld({
    required this.title,
    required this.agentProfileId,
    required this.activeProfiles,
    required this.allProfiles,
    required this.posts,
    required this.stories,
    required this.agent,
    required this.agentArchetype,
    required this.missionBrief,
  });

  final String title;
  final String agentProfileId;
  final List<SocialProfile> activeProfiles;
  final List<SocialProfile> allProfiles;
  final List<SocialPost> posts;
  final List<StoryBubble> stories;
  final AgentProfile agent;
  final AgentArchetype agentArchetype;
  final String missionBrief;
}

class PlayerBehavior {
  int clicksUsed = 0;
  int profileViews = 0;
  int wrongAccusations = 0;
  int storiesViewed = 0;
  final List<String> viewedProfileIds = [];
  final List<String> viewedStoryProfileIds = [];
}

class PlayerJokerState {
  bool triplePlay = false;
  bool shieldProfile = false;
  bool passTurn = false;
}

class AgentJokerState {
  bool hideReasoning = false;
  bool silent = false;
  bool timeDrain = false;
}

class AgentTurnResult {
  AgentTurnResult({
    required this.agentChatText,
    required this.tone,
    required this.reasoning,
    required this.profiles,
    required this.posts,
    required this.agentJoker,
    required this.reasoningHidden,
    this.specialAbility,
  });

  final String agentChatText;
  final MessageTone tone;
  final String reasoning;
  final List<SocialProfile> profiles;
  final List<SocialPost> posts;
  final AgentJokerType? agentJoker;
  final bool reasoningHidden;
  final AgentSpecialAbility? specialAbility;
}

const gameDurationSeconds = 180;
const playerActionsPerTurn = 2;
const maxWrongAccusations = 3;
