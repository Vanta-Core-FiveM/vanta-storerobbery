local Translations = {
    error = {
        minimum_police = "No hay suficientes policia (%{value} son requeridos)",
        not_driver = "No eres un conductor",
        demolish_vehicle = "No está permitido derribar vehículos ahora",
        process_canceled = "Proceso cancelado..",
        you_broke_the_lock_pick = "Has roto la ganzúa",
    },
    text = {
        the_cash_register_is_empty = "La caja registradora está vacía",
        try_combination = "[E] Ingresa la combinación",
        safe_opened = "Caja abierta",
        emptying_the_register= "Vaciando caja registradora..",
        safe_code = "Código de seguridad: "
    },
    email = {
        shop_robbery = "10-31 | Robo en progreso en Tienda",
        storerobbery_progress = "Robo en tienda en progreso"
    },
}

if GetConvar('vanta_locale', GetConvar('qb_locale', 'en')) == 'es' then
    Lang = Locale:new({
        phrases = Translations,
        warnOnMissing = true,
        fallbackLang = Lang,
    })
end
