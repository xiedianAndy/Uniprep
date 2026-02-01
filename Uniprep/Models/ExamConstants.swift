//
//  ExamConstants.swift
//  Uniprep
//
//  Created by 谢迪安 on 2026/1/13.
//

import Foundation

/// 考试分类枚举
enum ExamCategory: String, CaseIterable, Codable {
    case englishProficiency = "英语语言能力"
    case usUndergrad = "美国本科升学"
    case ap = "AP 课程"
    case aLevel = "A-Level"
    case ibDiploma = "IB Diploma"
    case hkdse = "HKDSE 香港中学文凭"
    case graduateProfessional = "研究生及专业入学"
    case other = "其他标准化考试"
    
    var icon: String {
        switch self {
        case .englishProficiency: return "bubble.left.and.bubble.right"
        case .usUndergrad: return "graduationcap"
        case .ap: return "book.closed"
        case .aLevel: return "doc.text"
        case .ibDiploma: return "globe"
        case .hkdse: return "flag"
        case .graduateProfessional: return "building.columns"
        case .other: return "pencil.and.outline"
        }
    }
}

/// 考试科目结构
struct ExamSubject: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: ExamCategory
    let minScore: Double
    let maxScore: Double
    let scoreStep: Double // 分数步长
    let unit: String // 分数单位（如"分"、"分"）
    
    /// 格式化分数显示
    func formatScore(_ score: Double) -> String {
        if scoreStep == 0.5 {
            return String(format: "%.1f", score)
        } else {
            return String(format: "%.0f", score)
        }
    }
}

/// 考试数据库
struct ExamDatabase {
    
    // MARK: - 英语语言能力
    
    static let englishProficiencyExams: [ExamSubject] = [
        ExamSubject(id: "ielts_academic", name: "IELTS 雅思 - 学术类", category: .englishProficiency,
                   minScore: 0, maxScore: 9.0, scoreStep: 0.5, unit: "分"),
        ExamSubject(id: "ielts_general", name: "IELTS 雅思 - 培训类", category: .englishProficiency,
                   minScore: 0, maxScore: 9.0, scoreStep: 0.5, unit: "分"),
        ExamSubject(id: "toefl_ibt", name: "TOEFL iBT 托福", category: .englishProficiency,
                   minScore: 0, maxScore: 120, scoreStep: 1, unit: "分"),
        ExamSubject(id: "duolingo", name: "Duolingo English Test", category: .englishProficiency,
                   minScore: 10, maxScore: 160, scoreStep: 5, unit: "分"),
        ExamSubject(id: "pte_academic", name: "PTE Academic", category: .englishProficiency,
                   minScore: 10, maxScore: 90, scoreStep: 1, unit: "分"),
        ExamSubject(id: "cambridge_fce", name: "Cambridge English FCE", category: .englishProficiency,
                   minScore: 140, maxScore: 190, scoreStep: 1, unit: "分"),
        ExamSubject(id: "cambridge_cae", name: "Cambridge English CAE", category: .englishProficiency,
                   minScore: 160, maxScore: 210, scoreStep: 1, unit: "分"),
        ExamSubject(id: "cambridge_cpe", name: "Cambridge English CPE", category: .englishProficiency,
                   minScore: 180, maxScore: 230, scoreStep: 1, unit: "分")
    ]
    
    // MARK: - 美国本科升学
    
    static let usUndergradExams: [ExamSubject] = [
        ExamSubject(id: "sat", name: "SAT", category: .usUndergrad,
                   minScore: 400, maxScore: 1600, scoreStep: 10, unit: "分"),
        ExamSubject(id: "act", name: "ACT", category: .usUndergrad,
                   minScore: 1, maxScore: 36, scoreStep: 1, unit: "分")
    ]
    
    // MARK: - AP 课程（全科目）
    
    static let apExams: [ExamSubject] = [
        ExamSubject(id: "ap_art_history", name: "AP 艺术史", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_biology", name: "AP 生物", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_calculus_ab", name: "AP 微积分 AB", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_calculus_bc", name: "AP 微积分 BC", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_chemistry", name: "AP 化学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_cs_a", name: "AP 计算机科学 A", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_cs_principles", name: "AP 计算机科学原理", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_micro_econ", name: "AP 微观经济学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_macro_econ", name: "AP 宏观经济学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_english_lang", name: "AP 英语语言与写作", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_english_lit", name: "AP 英语文学与写作", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_env_science", name: "AP 环境科学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_euro_history", name: "AP 欧洲历史", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_us_gov", name: "AP 美国政府与政治", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_comp_gov", name: "AP 比较政府与政治", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_human_geo", name: "AP 人文地理", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_latin", name: "AP 拉丁语", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_physics_1", name: "AP 物理 1", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_physics_2", name: "AP 物理 2", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_physics_c_em", name: "AP 物理 C - 电磁学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_physics_c_mech", name: "AP 物理 C - 力学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_psychology", name: "AP 心理学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_statistics", name: "AP 统计学", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_us_history", name: "AP 美国历史", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ap_world_history", name: "AP 世界历史", category: .ap,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "分")
    ]
    
    // MARK: - A-Level
    
    static let aLevelExams: [ExamSubject] = [
        ExamSubject(id: "alevel_math", name: "A-Level 数学", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_further_math", name: "A-Level 进阶数学", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_physics", name: "A-Level 物理", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_chemistry", name: "A-Level 化学", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_biology", name: "A-Level 生物", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_economics", name: "A-Level 经济", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_business", name: "A-Level 商业研究", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_psychology", name: "A-Level 心理学", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_cs", name: "A-Level 计算机科学", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_history", name: "A-Level 历史", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%"),
        ExamSubject(id: "alevel_geography", name: "A-Level 地理", category: .aLevel,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%")
    ]
    
    // MARK: - IB Diploma
    
    static let ibExams: [ExamSubject] = [
        // Group 1 - Language & Literature
        ExamSubject(id: "ib_lang_lit_hl", name: "IB 语言与文学 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_lang_lit_sl", name: "IB 语言与文学 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        // Group 2 - Language Acquisition
        ExamSubject(id: "ib_lang_acq_hl", name: "IB 语言习得 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_lang_acq_sl", name: "IB 语言习得 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        // Group 3 - Individuals & Societies
        ExamSubject(id: "ib_economics_hl", name: "IB 经济学 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_economics_sl", name: "IB 经济学 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_psychology_hl", name: "IB 心理学 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_psychology_sl", name: "IB 心理学 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        // Group 4 - Sciences
        ExamSubject(id: "ib_physics_hl", name: "IB 物理 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_physics_sl", name: "IB 物理 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_chemistry_hl", name: "IB 化学 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_chemistry_sl", name: "IB 化学 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_biology_hl", name: "IB 生物 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_biology_sl", name: "IB 生物 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        // Group 5 - Mathematics
        ExamSubject(id: "ib_math_aa_hl", name: "IB 数学分析 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_math_aa_sl", name: "IB 数学分析 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_math_ai_hl", name: "IB 数学应用 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_math_ai_sl", name: "IB 数学应用 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        // Group 6 - Arts
        ExamSubject(id: "ib_visual_arts_hl", name: "IB 视觉艺术 HL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分"),
        ExamSubject(id: "ib_visual_arts_sl", name: "IB 视觉艺术 SL", category: .ibDiploma,
                   minScore: 1, maxScore: 7, scoreStep: 1, unit: "分")
    ]
    
    // MARK: - HKDSE
    
    static let hkdseExams: [ExamSubject] = [
        ExamSubject(id: "hkdse_chinese", name: "HKDSE 中国语文", category: .hkdse,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "级"),
        ExamSubject(id: "hkdse_english", name: "HKDSE 英国语文", category: .hkdse,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "级"),
        ExamSubject(id: "hkdse_math", name: "HKDSE 数学", category: .hkdse,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "级"),
        ExamSubject(id: "hkdse_ls", name: "HKDSE 通识教育", category: .hkdse,
                   minScore: 1, maxScore: 5, scoreStep: 1, unit: "级")
    ]
    
    // MARK: - 研究生及专业入学
    
    static let graduateExams: [ExamSubject] = [
        ExamSubject(id: "gre", name: "GRE", category: .graduateProfessional,
                   minScore: 260, maxScore: 340, scoreStep: 1, unit: "分"),
        ExamSubject(id: "gmat", name: "GMAT", category: .graduateProfessional,
                   minScore: 200, maxScore: 800, scoreStep: 10, unit: "分"),
        ExamSubject(id: "lsat", name: "LSAT 法学院", category: .graduateProfessional,
                   minScore: 120, maxScore: 180, scoreStep: 1, unit: "分"),
        ExamSubject(id: "mcat", name: "MCAT 医学院", category: .graduateProfessional,
                   minScore: 472, maxScore: 528, scoreStep: 1, unit: "分"),
        ExamSubject(id: "dat", name: "DAT 牙医", category: .graduateProfessional,
                   minScore: 1, maxScore: 30, scoreStep: 1, unit: "分")
    ]
    
    // MARK: - 其他标准化考试
    
    static let otherExams: [ExamSubject] = [
        ExamSubject(id: "ged", name: "GED 美国高三同等学历", category: .other,
                   minScore: 100, maxScore: 200, scoreStep: 1, unit: "分"),
        ExamSubject(id: "eju", name: "EJU 日本留学考试", category: .other,
                   minScore: 0, maxScore: 800, scoreStep: 1, unit: "分"),
        ExamSubject(id: "olevel_math", name: "O-Level 数学", category: .other,
                   minScore: 0, maxScore: 100, scoreStep: 1, unit: "%")
    ]
    
    // MARK: - 辅助方法
    
    /// 根据分类获取考试列表
    static func getExams(for category: ExamCategory) -> [ExamSubject] {
        switch category {
        case .englishProficiency:
            return englishProficiencyExams
        case .usUndergrad:
            return usUndergradExams
        case .ap:
            return apExams
        case .aLevel:
            return aLevelExams
        case .ibDiploma:
            return ibExams
        case .hkdse:
            return hkdseExams
        case .graduateProfessional:
            return graduateExams
        case .other:
            return otherExams
        }
    }
    
    /// 获取所有考试
    static func getAllExams() -> [ExamSubject] {
        return englishProficiencyExams + usUndergradExams + apExams + 
               aLevelExams + ibExams + hkdseExams + graduateExams + otherExams
    }
    
    /// 根据 ID 查找考试
    static func findExam(by id: String) -> ExamSubject? {
        return getAllExams().first { $0.id == id }
    }
}
