local Translations = {
    error = {
        minimum_police = 'Not enough police (%{value} required)',
        process_canceled = 'Process canceled..',
        you_broke_the_lock_pick = 'You broke the lockpick',
        no_lockpick = 'You need a lockpick',
        in_use = 'Someone is already working on this',
        wrong_code = 'Wrong code (%{value} tries left)',
        locked_out = 'You can\'t risk another wrong code',
    },
    text = {
        the_cash_register_is_empty = 'The cash register is empty',
        try_combination = '[E] Try combination',
        try_combination_target = 'Try combination',
        safe_opened = 'Safe opened',
        emptying_the_register = 'Emptying the register..',
        safe_code = 'Safe Code: ',
    },
    progress = {
        cancel_hint = 'X to cancel',
    },
    email = {
        someone_is_trying_to_rob_a_store = 'Store robbery in progress (CAMERA ID: %{cameraId1})',
    },
}

Lang = Lang or Locale:new({
    phrases = Translations,
    warnOnMissing = true,
})
