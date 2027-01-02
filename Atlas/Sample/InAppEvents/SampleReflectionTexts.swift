//
//  SampleReflectionTexts.swift
//  Atlas
//

/// The Sample App's reflection event, in the page's languages. It starts two
/// weeks after the sample's today, whatever month that is, so its texts name
/// no season, month or year: the boards' Winter Reflection Challenge does.
enum SampleReflectionTexts {
    static let referenceName = "31-Day Reflection"

    private static let english = [
        "Reflection Challenge", "31 evenings, 31 gentle prompts",
        "Three lines a day for 31 days. Each evening, a new prompt about the day behind you and the one ahead.",
    ]
    private static let spanish = [
        "Reto de Reflexión", "31 noches, 31 preguntas con calma",
        "Tres líneas al día durante 31 días. Cada noche, una pregunta sobre el día que termina y el que llega.",
    ]

    /// The texts the developer wrote: name, short, long.
    static let written: [String: [String]] = [
        "en-US": english, "en-GB": english, "es-ES": spanish, "es-MX": spanish,
        "it": [
            "Sfida Riflessioni", "31 sere, 31 spunti con calma",
            "Tre righe al giorno per 31 giorni. Ogni sera, uno spunto sul giorno passato e su quello che arriva.",
        ],
    ]

    /// The suggested languages: name, short, long, why.
    static let suggested: [String: [String]] = [
        "de-DE": [
            "Reflexion in 31 Tagen", "31 Abende, 31 sanfte Impulse",
            "Drei Zeilen am Tag, 31 Tage lang. Jeden Abend ein neuer Impuls zum Tag, der war, und zum nächsten.",
            "Uses “Impulse” for prompts, like your German store page.",
        ],
        "ja": [
            "ふりかえりチャレンジ", "31日間、31のやさしい問い",
            "31日間、毎日3行だけ。毎晩、過ぎた一日とこれからの一日についての新しい問いが届きます。",
            "ふりかえり is the word your Japanese page uses for reflection.",
        ],
        "fr-FR": [
            "Défi Réflexion", "31 soirs, 31 questions en douceur",
            "Trois lignes par jour pendant 31 jours. Chaque soir, une question sur la journée passée et celle qui vient.",
            "Translated from English, in the voice of your French store page.",
        ],
        "pt-BR": [
            "Desafio de Reflexão", "31 noites, 31 perguntas com calma",
            "Três linhas por dia durante 31 dias. Toda noite, uma pergunta sobre o dia que passou e o que vem por aí.",
            "Translated from English, in the voice of your Brazilian store page.",
        ],
        "ar-SA": [
            "تحدي التأمل", "31 أمسية و31 سؤالًا هادئًا",
            "ثلاثة أسطر يوميًا لمدة 31 يومًا. كل مساء سؤال جديد عن اليوم الذي مضى واليوم القادم.",
            "Translated from English. Right to left, checked against your Arabic page.",
        ],
    ]
}
