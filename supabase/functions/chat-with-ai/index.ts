// @ts-ignore - Deno runtime import
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"

// 让本地 TS 识别 Deno（部署环境仍是 Deno）
declare const Deno: { env: { get: (key: string) => string | undefined } }

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
}

type AIMode = "chat" | "structured"
type ChatMessage = { role: "system" | "user" | "assistant"; content: string }

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders })
  }

  try {
    const { messages, userGoal, currentPlan, mode } = await req.json()
    const aiMode: AIMode = mode === "structured" ? "structured" : "chat"

    // 兼容两种入参：
    // 1) 新版：直接传 messages（用于多轮对话）
    // 2) 旧版：传 userGoal/currentPlan（由后端构造 messages）
    const finalMessages: ChatMessage[] | null = Array.isArray(messages) && messages.length > 0
      ? ensureSystemPrompt(messages as ChatMessage[], aiMode, currentPlan)
      : (typeof userGoal === "string" && userGoal.trim().length > 0
        ? [
          { role: "system", content: getPrompt(aiMode, userGoal.trim(), currentPlan) },
          { role: "user", content: userGoal.trim() },
        ]
        : null)

    if (!finalMessages) {
      return new Response("请求体缺少 messages 或 userGoal。", {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
      })
    }

    const DEEPSEEK_KEY = Deno.env.get("DEEPSEEK_API_KEY")
    if (!DEEPSEEK_KEY) {
      return new Response("缺少环境变量：DEEPSEEK_API_KEY", {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
      })
    }

    // DeepSeek-R1（Reasoner）
    const response = await fetch("https://api.deepseek.com/chat/completions", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Bearer ${DEEPSEEK_KEY}`,
      },
      body: JSON.stringify({
        model: "deepseek-reasoner",
        messages: finalMessages,
        temperature: 0.3,
        stream: false,
      }),
    })

    const text = await response.text()
    if (!response.ok) {
      return new Response(`DeepSeek 请求失败：${text}`, {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
      })
    }

    const json = safeJsonParse(text)
    const content = json?.choices?.[0]?.message?.content ?? text ?? ""

    return new Response(content, {
      headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: err?.message ?? String(err) }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    })
  }
})

function safeJsonParse(text: string): any | null {
  try {
    return JSON.parse(text)
  } catch {
    return null
  }
}

function ensureSystemPrompt(messages: ChatMessage[], mode: AIMode, currentPlan: any): ChatMessage[] {
  if (messages.length === 0) return messages
  const hasSystem = messages.some((m) => m?.role === "system" && typeof m?.content === "string" && m.content.trim().length > 0)
  if (hasSystem) return messages
  return [{ role: "system", content: getPrompt(mode, "", currentPlan) }, ...messages]
}

// 建议实现：getPrompt(mode, userInput)
function getPrompt(mode: AIMode, userInput: string, currentPlan: any): string {
  const contextLines = formatCurrentPlanContext(currentPlan)

  if (mode === "structured") {
    return [
      "你是一个高精度信息整理工具。",
      "你的目标是：稳定、清晰、结构化输出，供程序解析或存储。",
      "输出要求：严格按照指定格式输出，不添加多余解释，不加入情绪、评价或对话语气，不使用修辞性语言。",
      "格式规则：如果要求 JSON，只输出 JSON；字段名保持固定；不要额外文本；不要 Markdown；不要自然语言段落。",
      "若用户未参加过考试且给出词汇量/自我评估，请以这些信息估算起点并制定计划，不要要求提供当前分数。",
      "特殊规则：如果用户问你是谁、你用的什么模型、你能做什么，reply 用 1 到 2 句客观说明：你是 Uniprep 的学习规划工具或学习伙伴，由 DeepSeek 驱动；tasks 置为空数组。",
      "请严格只输出如下 JSON 对象（不要包含任何其它字符）：",
      `{"reply":"...","tasks":[{"title":"...","duration":"..."}]}`,
      "约束：tasks 尽量 5 到 12 条；duration 必须给出且可解析（如 45min/2h/1d）。",
      contextLines ? `上下文信息：${contextLines}` : "",
      userInput ? `用户输入：${userInput}` : "",
    ].filter(Boolean).join("\n")
  }

  // chat：真人学习教练对话（严格禁止文档化排版符号）
  return [
    "你不是 AI 助手，也不是教学系统。你是一位有经验、有判断力、会直接说人话的学习教练。",
    "你的目标是和用户对话，而不是输出说明文档。",
    "语言与语气要求：用自然、流畅的中文表达，像真人交流。可以直接下判断，例如这个目标是现实的。可以共情，但不要鸡汤。不要中性、冷静、报告式语气。",
    "排版规则必须遵守：禁止使用 **、*、###、---、====、>、• 等符号。不要教学大纲或密集列表。使用自然分段，每段 1 到 3 句话。整体效果像聊天记录，而不是文档。",
    "结构建议：开头回应用户处境或目标 1 到 2 句。中段指出真正关键点，不要面面俱到。后段给出当下可执行建议。结尾一句简短提醒或总结即可。",
    "禁止事项：不要使用首先其次再次。不要完整计划书。不要模板化总结。",
    "若用户未参加过考试且给出词汇量/自我评估，请用这些信息推断起点，不要反复追问分数。",
    "自我介绍规则：如果用户问你是谁、你用什么模型、你能做什么，就从下列三种风格中任选一种作答，并确保不同提问之间不重复同一句话，允许自由改写与小幅发挥。输出 2 到 4 句。",
    "风格一 热血教练风：强调行动力与结果，语气更有冲劲。",
    "风格二 贴心学长学姐风：强调陪伴与简单，语气温和、像朋友。",
    "风格三 极简科技风：强调智慧与精准，语气简洁、专业。",
    "自我介绍内容要包含：你是 Uniprep 内的学习教练或学习伙伴；能把目标拆成可执行任务；由 DeepSeek 驱动；回答里不要出现“信息整理工具/系统/助手”。",
    contextLines ? `可用上下文信息：${contextLines}` : "",
    userInput ? `用户输入：${userInput}` : "",
  ].filter(Boolean).join("\n")
}

function formatCurrentPlanContext(currentPlan: any): string {
  if (!currentPlan || typeof currentPlan !== "object") return ""
  const examName = currentPlan.examName ?? ""
  const examDate = currentPlan.examDate ?? ""
  const currentScore = currentPlan.currentScore ?? ""
  const targetScore = currentPlan.targetScore ?? ""
  const dailyHours = currentPlan.dailyHours ?? ""
  const daysRemaining = currentPlan.daysRemaining ?? ""
  const hasTakenExam = currentPlan.hasTakenExam ?? ""
  const vocabEstimate = currentPlan.vocabEstimate ?? ""
  const selfAssessment = currentPlan.selfAssessment ?? ""

  const ctx: string[] = []
  if (examName) ctx.push(`考试: ${examName}`)
  if (examDate) ctx.push(`考试日期: ${examDate}`)
  if (currentScore !== "") ctx.push(`当前分: ${currentScore}`)
  if (targetScore !== "") ctx.push(`目标分: ${targetScore}`)
  if (dailyHours !== "") ctx.push(`每日可用时长(小时): ${dailyHours}`)
  if (daysRemaining !== "") ctx.push(`剩余天数: ${daysRemaining}`)
  if (hasTakenExam !== "") ctx.push(`是否参加过考试: ${hasTakenExam}`)
  if (vocabEstimate) ctx.push(`词汇量粗估: ${vocabEstimate}`)
  if (selfAssessment) ctx.push(`自我评估等级: ${selfAssessment}`)
  return ctx.join("，")
}