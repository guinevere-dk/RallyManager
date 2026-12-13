# **상용 엔진(Godot 4 / Unity) 이식용 JSON 데이터 아키텍처 명세서**

## **1. 아키텍처 설계 목적**

본 문서는 웹 프로토타입(v2.0)에서 검증된 매치 엔진과 메타 게임 시스템을 **Godot 4 (GDScript/C#)** 또는 **Unity (C#)** 프로젝트로 이식할 때, 코드 수정 없이 콘텐츠 패치(v1.0.5 \~ v1.3)를 수행하고 유저의 진행 상태를 안전하게 저장하기 위한 **2계층 JSON 데이터 스키마**를 정의합니다.

> * **MasterData.json (정적 읽기 전용 데이터):** 앱 번들(Resources / StreamingAssets)에 포함되는 밸런스 상수, 플레이북 조건, 이벤트 풀, 특성 정의.  
> * **SaveState.json (동적 직렬화 데이터):** 로컬 디스크(user:// 또는 Application.persistentDataPath)에 매 ux_step 전환 시 저장되는 유저 세이브 파일.

## **2. 정적 마스터 데이터 (MasterData.json) 스키마 및 예시**

{  
  "schema_version": "1.5.1",  
  "engine_constants": {  
    "regular_set_points": 25,  
    "final_set_points": 15,  
    "min_point_diff": 2,  
    "max_subs_per_set": 6,  
    "double_switch_roundtrip_subs": 4,  
    "shake_trigger_threshold": 70,  
    "combined_debuff_floor": 0.72,  
    "sideout_shake_relief": -15,  
    "callout_fade_seconds": {  
      "speed_1x": 1.20,  
      "speed_2x": 0.75,  
      "speed_3x": 0.50  
    },  
    "bailout_policy": {  
      "trigger_below_funds": 0,  
      "emergency_grant": 3000,  
      "owner_trust_penalty": -25,  
      "fa_ban_weeks": 1  
    }  
  },  
  "playbooks": [  
    {  
      "id": "pb_open_basic",  
      "name": "기본 오픈 공격",  
      "tier": "basic",  
      "difficulty": 16,  
      "req_stats": {},  
      "attack_bonus": 0,  
      "block_split_factor": 1.12  
    },  
    {  
      "id": "pb_b_to_c_fake",  
      "name": "B-to-C 시간차 페이크",  
      "tier": "advanced",  
      "unlock_coach_role": "offense",  
      "difficulty": 38,  
      "req_stats": { "S.set": 75, "S.vis": 70 },  
      "attack_bonus": 16,  
      "block_split_factor": 0.85  
    },  
    {  
      "id": "pb_slide_attack",  
      "name": "외발 이동공격",  
      "tier": "signature",  
      "unlock_coach_role": "offense",  
      "difficulty": 44,  
      "req_stats": { "MB.spd": 85, "S.vis": 75 },  
      "attack_bonus": 22,  
      "block_split_factor": 0.80  
    }  
  ],  
  "traits": [  
    {  
      "id": "trait_clutch_heart",  
      "name": "강심장",  
      "type": "positive",  
      "effect": { "clutch_shake_immune": true, "clutch_stat_mult": 1.06 }  
    },  
    {  
      "id": "trait_glass_mental",  
      "name": "유리멘탈",  
      "type": "negative",  
      "effect": { "shake_gain_mult": 1.50 },  
      "evolution": {  
        "target_trait_id": "trait_clutch_heart",  
        "req_clutch_plays": 3  
      }  
    },  
    {  
      "id": "trait_onepoint_server",  
      "name": "원포인트 서버",  
      "type": "positive",  
      "effect": { "first_sub_serve_bonus": 18, "first_sub_err_reduce": -0.05 }  
    }  
  ],  
  "events": [  
    {  
      "id": "evt_ace_ankle_sprain",  
      "phase": "season",  
      "ux_step": 3,  
      "title": "주전 에이스 경미한 발목 염좌",  
      "trigger_conditions": {  
        "min_available_roster": 8,  
        "after_five_set_match": true  
      },  
      "choices": [  
        {  
          "label": "A. 테이핑 후 진통제 투혼",  
          "effects": { "target_stat_mult": 0.90, "duration_matches": 1, "injury_risk": 0.25 },  
          "news_template": "[부상 투혼] {player_name}, 발목 테이핑 감고 다음 경기 강행군 예고!"  
        },  
        {  
          "label": "B. 1경기 완전 결장 보호",  
          "effects": { "target_unavailable_matches": 1, "post_recovery_cmp_bonus": 3 },  
          "news_template": "[선수 보호] {team_name} 감독, 에이스 {player_name}에게 1경기 휴식 부여 결정"  
        }  
      ]  
    }  
  ]  
}

## **3. 동적 세이브 데이터 (SaveState.json) 스키마 및 예시**

8개 구단 프로 리그의 순위 산정, AI 팀 간 경기 시뮬레이션, 그리고 시즌 종료 후 역순 신인 드래프트 순번 배정을 위해 최상위 루트에 **league_state** 객체를 포함합니다.  
{  
  "save_meta": {  
    "slot_id": 1,  
    "scenario_id": "rebuild_dynasty",  
    "season": 1,  
    "week": 3,  
    "ux_step": 4,  
    "last_saved_utc": "2026-11-28T11:38:00Z"  
  },  
  "club_status": {  
    "club_id": "home",  
    "club_name": "블루 스톰 VC",  
    "funds": 16500,  
    "owner_trust": 78,  
    "fa_ban_weeks_left": 0,  
    "scouting_facility_level": 2,  
    "training_done_this_week": false,  
    "active_match_buff_id": null,  
    "coaches": {  
      "head": { "id": "c_head_b", "grade": "B", "name": "김전술", "wage": 40 },  
      "offense": { "id": "c_off_a", "grade": "A", "name": "강스파이크", "wage": 70 },  
      "defense": null,  
      "fitness": null  
    }  
  },  
  "roster_management": {  
    "starter_ids": ["h1", "h2", "h3", "h4", "h5", "h6"],  
    "libero_id": "hL",  
    "bench_ids": ["hBS", "hBOP", "hBOH"],  
    "players": {  
      "h1": {  
        "num": 1,  
        "name": "윤서준",  
        "pos": "S",  
        "age": 25,  
        "potential": "A",  
        "wage": 65,  
        "unavailable_matches": 0,  
        "clutch_plays_accum": 1,  
        "traits": ["trait_commander"],  
        "stats": {  
          "srv": 72, "pwr": 58, "tec": 78, "set": 86,  
          "rcv": 60, "blk": 54, "dig": 68,  
          "jmp": 65, "spd": 74, "sta": 80,  
          "vis": 84, "foc": 80, "clt": 78, "cmp": 82  
        },  
        "appearance": { "body": "avg", "hair": 3, "skin": 2 }  
      }  
    }  
  },  
  "league_state": {  
    "standings": [  
      { "club_id": "opp2", "name": "타이탄 월", "wins": 2, "losses": 0, "sets_won": 6, "sets_lost": 1, "points": 6 },  
      { "club_id": "home", "name": "블루 스톰 VC", "wins": 2, "losses": 0, "sets_won": 6, "sets_lost": 2, "points": 6 },  
      { "club_id": "opp1", "name": "레드 피닉스", "wins": 1, "losses": 1, "sets_won": 4, "sets_lost": 4, "points": 3 }  
    ],  
    "schedule": [  
      { "round": 1, "home_id": "home", "away_id": "opp1", "completed": true, "set_score": "3:1" },  
      { "round": 2, "home_id": "opp2", "away_id": "home", "completed": true, "set_score": "1:3" },  
      { "round": 3, "home_id": "home", "away_id": "opp3", "completed": false, "set_score": null }  
    ],  
    "ai_clubs": {  
      "opp1": {  
        "name": "레드 피닉스",  
        "ai_tier": "strong",  
        "funds": 21000,  
        "starter_ids": ["a1", "a2", "a3", "a4", "a5", "a6"],  
        "libero_id": "aL",  
        "bench_ids": ["aBS", "aBOP"],  
        "players": {}  
      }  
    }  
  },  
  "narrative_and_analytics": {  
    "nemesis_player_ids": ["a4"],  
    "recent_news_feed": [  
      "[2R 결과] 치밀한 로테이션 수싸움 적중! 블루 스톰, 타이탄 월 꺾고 2연승 질주!"  
    ],  
    "opponent_heatmap_logs": {  
      "opp1": {  
        "weak_receive_zones": [{ "x": 0.72, "y": 0.76, "fail_rate": 0.44 }],  
        "attack_vectors": [{ "from": "OP", "course": "cross", "ratio": 0.74 }]  
      }  
    }  
  }  
}

## **4. 엔진 이식 시 권장 폴더 구조 (Godot 4 / Unity 공통 표준)**

PixelVolleyballManager/  
├── data/  
│   └── MasterData.json               # 정적 밸런스 상수, 플레이북, 이벤트, 특성 테이블  
├── core/                             # 엔진 비의존 순수 로직 계층 (테스트 및 재사용 용이)  
│   ├── MatchEngine.gd (.cs)          # 5단계 랠리 상태 머신 및 14대 스탯 수식 계산기  
│   ├── RotationManager.gd (.cs)      # 6인 로테이션, 리베로 예외 교체, 더블 스위치·잔여교체 방어  
│   ├── AiDirector.gd (.cs)           # AI 감독 3단계 전술 대응 & 드래프트 오차 난수 모델  
│   └── SeasonSimulator.gd (.cs)      # 11단계 주간 루프, 경제/주급 정산, 이벤트 트리거  
├── ui/  
│   ├── InputHandler.gd (.cs)         # 모바일 터치(44pt+) 및 PC(Steam) 단축키 통합 추상화  
│   ├── CourtRenderer.gd (.cs)        # 모듈형 도트 파츠 합성, 후위 세터 침투, 듀얼 채널 말풍선  
│   ├── HeatmapDrawer.gd (.cs)        # 전력 분석실 코트 히트맵 및 공격 화살표 렌더링  
│   └── Views/                        # 허브, 분석실, 라커룸, 이적시장, 드래프트, 매치 HUD  
└── save/  
    └── SaveManager.gd (.cs)          # SaveState.json 직렬화 및 버전 마이그레이션  
