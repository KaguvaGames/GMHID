if (editing)
{
    text = keyboard_string;
    if (keyboard_check_pressed(vk_enter)) editing = false;
}
