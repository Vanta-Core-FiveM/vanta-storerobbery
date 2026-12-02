local Translations = {
    error = {
        minimum_police = "Pas assez de policiers (%{value} Requis)",
        not_driver = "Vous n'êtes pas le conducteur",
        process_canceled = "Annulé..",
        you_broke_the_lock_pick = "Vous avez cassé l'outil de crochetage",
    },
    text = {
        the_cash_register_is_empty = "La caisse est vide",
        try_combination = "[E] Essayer la combinaison",
        safe_opened = "Coffre-fort ouvert",
        emptying_the_register= "Vide la caisse..",
        safe_code = "Code du Coffre-fort: "
    },
    email = {
        shop_robbery = "10-31 | Braquage de superette",
        storerobbery_progress = "Braquage de superette en cours"
    },
}

if GetConvar('vanta_locale', GetConvar('qb_locale', 'en')) == 'fr' then
    Lang = Locale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
    })
end
