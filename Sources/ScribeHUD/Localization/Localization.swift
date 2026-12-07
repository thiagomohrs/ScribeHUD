import Foundation

enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case ptBR = "pt-BR"
    case en = "en"
    case es = "es"
    case de = "de"
    case fr = "fr"
    case ru = "ru"
    case ko = "ko"
    case ja = "ja"
    case zhHans = "zh-Hans"
    case th = "th"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .ptBR: return "🇧🇷 Português (Brasil)"
        case .en: return "🇺🇸 English"
        case .es: return "🇪🇸 Español"
        case .de: return "🇩🇪 Deutsch"
        case .fr: return "🇫🇷 Français"
        case .ru: return "🇷🇺 Русский"
        case .ko: return "🇰🇷 한국어"
        case .ja: return "🇯🇵 日本語"
        case .zhHans: return "🇨🇳 简体中文"
        case .th: return "🇹🇭 ไทย"
        }
    }

    var ocrLanguages: [String] {
        return [
            rawValue,
            "en-US"
        ]
    }

    static var systemDefault: AppLanguage {
        guard let first = Locale.preferredLanguages.first else { return .en }
        switch first {
        case "pt-BR": return .ptBR
        case "en": return .en
        case "es": return .es
        case "de": return .de
        case "fr": return .fr
        case "ru": return .ru
        case "ko": return .ko
        case "ja": return .ja
        case "zh-Hans": return .zhHans
        case "th": return .th
        default: return .en
        }
    }
}

enum L10nKey: String, CaseIterable, Sendable {
    case lockedMode
    case interactiveMode
    case noBuild
    case openGuide
    case generalTips
    case buildTips
    case previous
    case next
    case copy
    case unknownZone
    case waitingLog

    case catCampaign
    case catBosses
    case catAtlas
    case catCraft
    case catLeague

    case trigLevelUp
    case trigZone
    case trigBoss
    case trigOCR
    case trigLeague
    case trigItem

    case badgeSpirit
    case badgePassives
    case badgeResistance

    case gradeExcellent
    case gradeGood
    case gradeSituational
    case gradeIgnore

    case menuActiveBuild
    case menuActiveGuides
    case menuImportBuild
    case menuShowOverlay
    case menuHideOverlay
    case menuInteractive
    case menuLockClickThrough
    case menuInspectItem
    case menuScanScreen
    case menuLanguage
    case menuOpenBuilds
    case menuOpenGuides
    case menuReloadLibrary
    case menuSelectClient
    case menuResetProgress
    case menuQuit

    case importTitle
    case importTabPoB
    case importTabWeb
    case importTabEditor
    case importPoBPrompt
    case importPoBButton
    case importWebPrompt
    case importWebButton
    case importCancel
    case importSave
}

enum L10n {
    static func t(_ key: L10nKey, _ lang: AppLanguage) -> String {
        switch (key, lang) {
        // Locked Mode
        case (.lockedMode, .ptBR): return "Modo Bloqueado"
        case (.lockedMode, .en): return "Locked Mode"
        case (.lockedMode, .es): return "Modo Bloqueado"
        case (.lockedMode, .de): return "Blockierter Modus"
        case (.lockedMode, .fr): return "Mode Verrouillé"
        case (.lockedMode, .ru): return "Режим блокировки"
        case (.lockedMode, .ko): return "잠금 모드"
        case (.lockedMode, .ja): return "ロックモード"
        case (.lockedMode, .zhHans): return "锁定模式"
        case (.lockedMode, .th): return "โหมดล็อก"

        // Interactive Mode
        case (.interactiveMode, .ptBR): return "Modo Interativo"
        case (.interactiveMode, .en): return "Interactive Mode"
        case (.interactiveMode, .es): return "Modo Interactivo"
        case (.interactiveMode, .de): return "Interaktiver Modus"
        case (.interactiveMode, .fr): return "Mode interactif"
        case (.interactiveMode, .ru): return "Интерактивный режим"
        case (.interactiveMode, .ko): return "인터랙티브 모드"
        case (.interactiveMode, .ja): return "インタラクティブモード"
        case (.interactiveMode, .zhHans): return "交互模式"
        case (.interactiveMode, .th): return "โหมดโต้ตอบ"

        // No Build
        case (.noBuild, .ptBR): return "Nenhum build encontrado"
        case (.noBuild, .en): return "No Build Found"
        case (.noBuild, .es): return "No se encontró ningún build"
        case (.noBuild, .de): return "Kein Build gefunden"
        case (.noBuild, .fr): return "Aucun build trouvé"
        case (.noBuild, .ru): return "Не найден ни один билд"
        case (.noBuild, .ko): return "빌드를 찾을 수 없습니다"
        case (.noBuild, .ja): return "ビルドが見つかりません"
        case (.noBuild, .zhHans): return "未找到任何构建"
        case (.noBuild, .th): return "ไม่พบบิลด์"

        // Open Guide
        case (.openGuide, .ptBR): return "Abrir Guia"
        case (.openGuide, .en): return "Open Guide"
        case (.openGuide, .es): return "Abrir Guía"
        case (.openGuide, .de): return "Leitfaden öffnen"
        case (.openGuide, .fr): return "Ouvrir le guide"
        case (.openGuide, .ru): return "Открыть руководство"
        case (.openGuide, .ko): return "가이드 열기"
        case (.openGuide, .ja): return "ガイドを開く"
        case (.openGuide, .zhHans): return "打开指南"
        case (.openGuide, .th): return "เปิดคู่มือ"

        // General Tips
        case (.generalTips, .ptBR): return "Dicas Gerais"
        case (.generalTips, .en): return "General Tips"
        case (.generalTips, .es): return "Consejos Generales"
        case (.generalTips, .de): return "Allgemeine Tipps"
        case (.generalTips, .fr): return "Conseils Généraux"
        case (.generalTips, .ru): return "Общие советы"
        case (.generalTips, .ko): return "일반 팁"
        case (.generalTips, .ja): return "一般的なヒント"
        case (.generalTips, .zhHans): return "一般提示"
        case (.generalTips, .th): return "คำแนะนำทั่วไป"

        // Build Tips
        case (.buildTips, .ptBR): return "Dicas de Construção"
        case (.buildTips, .en): return "Build Tips"
        case (.buildTips, .es): return "Consejos de Construcción"
        case (.buildTips, .de): return "Build-Tipps"
        case (.buildTips, .fr): return "Conseils de Construction"
        case (.buildTips, .ru): return "Советы по сборке"
        case (.buildTips, .ko): return "빌드 팁"
        case (.buildTips, .ja): return "ビルドのヒント"
        case (.buildTips, .zhHans): return "构建提示"
        case (.buildTips, .th): return "คำแนะนำการสร้าง"

        // Previous
        case (.previous, .ptBR): return "Anterior"
        case (.previous, .en): return "Previous"
        case (.previous, .es): return "Anterior"
        case (.previous, .de): return "Zurück"
        case (.previous, .fr): return "Précédent"
        case (.previous, .ru): return "Предыдущий"
        case (.previous, .ko): return "이전"
        case (.previous, .ja): return "前へ"
        case (.previous, .zhHans): return "上一个"
        case (.previous, .th): return "ก่อนหน้า"

        // Next
        case (.next, .ptBR): return "Próximo"
        case (.next, .en): return "Next"
        case (.next, .es): return "Siguiente"
        case (.next, .de): return "Nächster"
        case (.next, .fr): return "Suivant"
        case (.next, .ru): return "Следующий"
        case (.next, .ko): return "다음"
        case (.next, .ja): return "次へ"
        case (.next, .zhHans): return "下一个"
        case (.next, .th): return "ถัดไป"

        // Copy
        case (.copy, .ptBR): return "Copiar"
        case (.copy, .en): return "Copy"
        case (.copy, .es): return "Copiar"
        case (.copy, .de): return "Kopieren"
        case (.copy, .fr): return "Copier"
        case (.copy, .ru): return "Копировать"
        case (.copy, .ko): return "복사"
        case (.copy, .ja): return "コピー"
        case (.copy, .zhHans): return "复制"
        case (.copy, .th): return "คัดลอก"

        // Unknown Zone
        case (.unknownZone, .ptBR): return "Zona desconhecida"
        case (.unknownZone, .en): return "Unknown Zone"
        case (.unknownZone, .es): return "Zona desconocida"
        case (.unknownZone, .de): return "Unbekannte Zone"
        case (.unknownZone, .fr): return "Zone inconnue"
        case (.unknownZone, .ru): return "Неизвестная зона"
        case (.unknownZone, .ko): return "알 수 없는 지역"
        case (.unknownZone, .ja): return "不明なゾーン"
        case (.unknownZone, .zhHans): return "未知区域"
        case (.unknownZone, .th): return "โซนที่ไม่รู้จัก"

        // Waiting Log
        case (.waitingLog, .ptBR): return "Aguardando log..."
        case (.waitingLog, .en): return "Waiting Log..."
        case (.waitingLog, .es): return "Esperando log..."
        case (.waitingLog, .de): return "Warte auf Log..."
        case (.waitingLog, .fr): return "En attente du journal..."
        case (.waitingLog, .ru): return "Ожидание журнала..."
        case (.waitingLog, .ko): return "로그 기다리는 중..."
        case (.waitingLog, .ja): return "ログを待機中..."
        case (.waitingLog, .zhHans): return "等待日志..."
        case (.waitingLog, .th): return "กำลังรอ Log..."

        // Categories
        case (.catCampaign, .ptBR): return "Campanha"
        case (.catCampaign, .en): return "Campaign"
        case (.catCampaign, .es): return "Campaña"
        case (.catCampaign, .de): return "Kampagne"
        case (.catCampaign, .fr): return "Campagne"
        case (.catCampaign, .ru): return "Кампания"
        case (.catCampaign, .ko): return "캠페인"
        case (.catCampaign, .ja): return "キャンペーン"
        case (.catCampaign, .zhHans): return "战役"
        case (.catCampaign, .th): return "แคมเปญ"

        case (.catBosses, .ptBR): return "Chefes"
        case (.catBosses, .en): return "Bosses"
        case (.catBosses, .es): return "Jefes"
        case (.catBosses, .de): return "Bossen"
        case (.catBosses, .fr): return "Bosses"
        case (.catBosses, .ru): return "Боссы"
        case (.catBosses, .ko): return "보스"
        case (.catBosses, .ja): return "ボス"
        case (.catBosses, .zhHans): return "首领"
        case (.catBosses, .th): return "บอส"

        case (.catAtlas, .ptBR): return "Átla"
        case (.catAtlas, .en): return "Atlas"
        case (.catAtlas, .es): return "Átla"
        case (.catAtlas, .de): return "Atlas"
        case (.catAtlas, .fr): return "Atlas"
        case (.catAtlas, .ru): return "Атлас"
        case (.catAtlas, .ko): return "아틀라스"
        case (.catAtlas, .ja): return "アトラス"
        case (.catAtlas, .zhHans): return "地图"
        case (.catAtlas, .th): return "แอตลาส"

        case (.catCraft, .ptBR): return "Ferramentas"
        case (.catCraft, .en): return "Crafting"
        case (.catCraft, .es): return "Herramientas"
        case (.catCraft, .de): return "Fertigung"
        case (.catCraft, .fr): return "Fabrication"
        case (.catCraft, .ru): return "Крафтинг"
        case (.catCraft, .ko): return "제작"
        case (.catCraft, .ja): return "クラフト"
        case (.catCraft, .zhHans): return "制作"
        case (.catCraft, .th): return "การประกอบ"

        case (.catLeague, .ptBR): return "Liga"
        case (.catLeague, .en): return "League"
        case (.catLeague, .es): return "Liga"
        case (.catLeague, .de): return "Liga"
        case (.catLeague, .fr): return "Ligue"
        case (.catLeague, .ru): return "Лига"
        case (.catLeague, .ko): return "리그"
        case (.catLeague, .ja): return "リーグ"
        case (.catLeague, .zhHans): return "联赛"
        case (.catLeague, .th): return "ลีก"

        // Triggers
        case (.trigLevelUp, .ptBR): return "Nível Elevado"
        case (.trigLevelUp, .en): return "Level Up"
        case (.trigLevelUp, .es): return "Nivel Elevado"
        case (.trigLevelUp, .de): return "Level Up"
        case (.trigLevelUp, .fr): return "Niveau Augmenté"
        case (.trigLevelUp, .ru): return "Уровень повышен"
        case (.trigLevelUp, .ko): return "레벨업"
        case (.trigLevelUp, .ja): return "レベルアップ"
        case (.trigLevelUp, .zhHans): return "等级提升"
        case (.trigLevelUp, .th): return "เลเวลเพิ่มขึ้น"

        case (.trigZone, .ptBR): return "Zona"
        case (.trigZone, .en): return "Zone"
        case (.trigZone, .es): return "Zona"
        case (.trigZone, .de): return "Zone"
        case (.trigZone, .fr): return "Zone"
        case (.trigZone, .ru): return "Зона"
        case (.trigZone, .ko): return "지역"
        case (.trigZone, .ja): return "ゾーン"
        case (.trigZone, .zhHans): return "区域"
        case (.trigZone, .th): return "โซน"

        case (.trigBoss, .ptBR): return "Chefe"
        case (.trigBoss, .en): return "Boss"
        case (.trigBoss, .es): return "Jefe"
        case (.trigBoss, .de): return "Boss"
        case (.trigBoss, .fr): return "Boss"
        case (.trigBoss, .ru): return "Босс"
        case (.trigBoss, .ko): return "보스"
        case (.trigBoss, .ja): return "ボス"
        case (.trigBoss, .zhHans): return "首领"
        case (.trigBoss, .th): return "บอส"

        case (.trigOCR, .ptBR): return "OCR"
        case (.trigOCR, .en): return "OCR"
        case (.trigOCR, .es): return "OCR"
        case (.trigOCR, .de): return "OCR"
        case (.trigOCR, .fr): return "OCR"
        case (.trigOCR, .ru): return "OCR"
        case (.trigOCR, .ko): return "OCR"
        case (.trigOCR, .ja): return "OCR"
        case (.trigOCR, .zhHans): return "OCR"
        case (.trigOCR, .th): return "OCR"

        case (.trigLeague, .ptBR): return "Liga"
        case (.trigLeague, .en): return "League"
        case (.trigLeague, .es): return "Liga"
        case (.trigLeague, .de): return "Liga"
        case (.trigLeague, .fr): return "Ligue"
        case (.trigLeague, .ru): return "Лига"
        case (.trigLeague, .ko): return "리그"
        case (.trigLeague, .ja): return "リーグ"
        case (.trigLeague, .zhHans): return "联赛"
        case (.trigLeague, .th): return "ลีก"

        default:
            return extraTable[key]?[lang] ?? extraTable[key]?[.en] ?? key.rawValue
        }
    }
}
