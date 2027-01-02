/*
 * Tofu Worldview: how the collection's mounts ride, beyond the speeds in their summon spells (tools/tiers.py, data/traits.tsv, data/scaling.tsv).
 *
 * A summon spell has three effects and the mounted aura takes one, so everything else a mount can do comes from the scripts below, each named on the spell in spell_script_names:
 * - spell_retail_mounts_scaling: +60% on the ground below Journeyman Riding (150), like a stock apprentice mount.
 * - spell_retail_mounts_swim_<n>, _water_walk, _slow_fall: while the mount is up the rider also has a hidden server-only aura (900091 to 900097, data/sql/db-world/mod_retail_collection_traits.sql). The client learns of its effect from the core's own speed, water walk, and feather fall packets, and shows no buff.
 * - spell_retail_mounts_parachute: getting off in the air opens the stock parachute (45472, the one the core uses over Dalaran).
 *
 * - spell_retail_mounts_water_only: can be summoned only while swimming, and leaving the water takes the rider off. Its summon spell has no ground speed.
 * - spell_retail_mounts_surface_<n>: +n% on the water's surface, where a water walker runs, and the summon spell's ground speed on land.
 * - spell_retail_mounts_shapeshift: the rider turns into the mount, as retail does with it. The mount is ridden as any other; only the rider's body is hidden, by a hidden aura of its own (SHAPES, data/sql/db-world/mod_retail_collection_forms.sql).
 * - spell_retail_mounts_shape: on that hidden aura. The invisible body does not hide the weapons, so the fields the client draws them from are emptied while it is up.
 * - spell_retail_mounts_hivemind: +10% speed, in the air and on the ground, for each player who rides along.
 *
 * A mount has one ground speed, the same everywhere (Chris, 2026-12-27); only water and the passengers of a Hivemind change it.
 *
 * Released under the MIT License.
 */

#include "Player.h"
#include "ScriptMgr.h"
#include "SpellAuraEffects.h"
#include "SpellAuras.h"
#include "SpellInfo.h"
#include "SpellScript.h"
#include "SpellScriptLoader.h"
#include "Vehicle.h"
#include <algorithm>
#include <array>
#include <utility>

namespace
{
    constexpr uint16 RIDING_SKILL_JOURNEYMAN = 150;
    constexpr int32 APPRENTICE_MOUNT_SPEED = 60;  // +60%, a stock apprentice mount

    // Server-only auras (spell_dbc), one effect each.
    constexpr uint32 SPELL_SWIM_30 = 900091;
    constexpr uint32 SPELL_SWIM_100 = 900092;
    constexpr uint32 SPELL_SWIM_150 = 900093;
    constexpr uint32 SPELL_SWIM_280 = 900094;
    constexpr uint32 SPELL_WATER_WALK = 900095;
    constexpr uint32 SPELL_SLOW_FALL = 900096;
    constexpr uint32 SPELL_SWIM_60 = 900097;

    // The mounts a player turns into, each with the hidden transform of its rider: an invisible body whose portrait is the mount's icon.
    constexpr std::array<std::pair<uint32, uint32>, 7> SHAPES =
    { {
        { 400407, 900130 }, // Sandstone Drake
        { 400455, 900131 }, // Obsidian Nightwing
        { 401025, 900132 }, // The Hivemind
        { 401217, 900136 }, // G.M.O.D.
        { 401545, 900133 }, // Divine Kiss of Ohn'ahra
        { 401727, 900134 }, // Tarecgosa's Visage
        { 402339, 900135 }  // Jani's Trashpile
    } };

    constexpr uint32 ShapeOf(uint32 mount)
    {
        for (auto const& [spell, shape] : SHAPES)
            if (spell == mount)
                return shape;

        return 0;
    }

    constexpr std::array<uint8, 3> WEAPON_SLOTS = { EQUIPMENT_SLOT_MAINHAND, EQUIPMENT_SLOT_OFFHAND, EQUIPMENT_SLOT_RANGED };

    // What others and the player's own client see in a weapon slot; the item stays equipped. SetVisibleItemSlot fills the fields again.
    void HideWeapon(Player* player, uint8 slot)
    {
        player->SetUInt32Value(PLAYER_VISIBLE_ITEM_1_ENTRYID + (slot * 2), 0);
        player->SetUInt32Value(PLAYER_VISIBLE_ITEM_1_ENCHANTMENT + (slot * 2), 0);
    }

    constexpr int32 HIVEMIND_SPEED = 10;      // percent for each passenger

    constexpr uint32 SPELL_PARACHUTE = 45472;
    constexpr float PARACHUTE_HEIGHT = 8.0f;  // yards above the ground from which getting off opens it

    constexpr Milliseconds RIDE_CHECK = 250ms;
    constexpr float WADING_DEPTH = 1.0f;      // yards; the core's own test (AURA_INTERRUPT_FLAG_NOT_UNDERWATER) goes by the mounted height and would want up to 2.7
    constexpr uint8 DRY_CHECKS = 3;           // checks in a row out of the water before the rider gets off, so that leaping out of it does not count
    constexpr float SURFACE_HEIGHT = 0.3f;    // yards above the water that still count as standing on it

    // Calls check(player) every RIDE_CHECK while the player has the aura and is in the world; ends with the aura, or when check says false. The queue is destroyed with the player.
    template <typename Check>
    void WatchRide(Player* player, uint32 mount, Check check)
    {
        player->m_Events.AddEventAtOffset([player, mount, check]() mutable
        {
            if (!player->HasAura(mount))
                return;

            if (!player->IsInWorld() || player->IsBeingTeleported() || check(player))
                WatchRide(player, mount, check);
        }, RIDE_CHECK);
    }
}

class spell_retail_mounts_scaling : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_scaling);

    void CalculateSpeed(AuraEffect const* aurEff, int32& amount, bool& /*canBeRecalculated*/)
    {
        Unit* caster = aurEff->GetCaster();
        Player* player = caster ? caster->ToPlayer() : nullptr;
        if (!player)
            return;

        if (player->GetPureSkillValue(SKILL_RIDING) < RIDING_SKILL_JOURNEYMAN && amount > APPRENTICE_MOUNT_SPEED)
            amount = APPRENTICE_MOUNT_SPEED;
    }

    void Register() override
    {
        DoEffectCalcAmount += AuraEffectCalcAmountFn(spell_retail_mounts_scaling::CalculateSpeed, EFFECT_ALL, SPELL_AURA_MOD_INCREASE_MOUNTED_SPEED);
    }
};

// One hidden aura on the rider for as long as the mount is up; registered once per aura. With none given it is the one of the mount's shape.
class spell_retail_mounts_helper : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_helper);

public:
    explicit spell_retail_mounts_helper(uint32 helper = 0) : AuraScript(), _helper(helper) { }

private:
    bool Validate(SpellInfo const* spellInfo) override
    {
        return ValidateSpellInfo({ _helper ? _helper : ShapeOf(spellInfo->Id) });
    }

    uint32 Helper() const
    {
        return _helper ? _helper : ShapeOf(GetId());
    }

    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player)
            return;

        if (player->IsInWorld())
        {
            player->AddAura(Helper(), player);
            return;
        }

        // A mount saved at logout is loaded before the player is in the world: add the aura on the first update there. The queue is destroyed with the player.
        uint32 helper = Helper();
        uint32 mount = GetId();
        player->m_Events.AddEventAtOffset([player, helper, mount]()
        {
            if (player->HasAura(mount))
                player->AddAura(helper, player);
        }, 1ms);
    }

    void HandleRemove(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        GetTarget()->RemoveAurasDueToSpell(Helper());
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_helper::HandleApply, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
        AfterEffectRemove += AuraEffectRemoveFn(spell_retail_mounts_helper::HandleRemove, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }

    uint32 _helper;
};

class spell_retail_mounts_shape : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_shape);

    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        if (Player* player = GetTarget()->ToPlayer())
            for (uint8 slot : WEAPON_SLOTS)
                HideWeapon(player, slot);
    }

    void HandleRemove(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        if (Player* player = GetTarget()->ToPlayer())
            for (uint8 slot : WEAPON_SLOTS)
                player->SetVisibleItemSlot(slot, player->GetItemByPos(INVENTORY_SLOT_BAG_0, slot));
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_shape::HandleApply, EFFECT_0, SPELL_AURA_TRANSFORM, AURA_EFFECT_HANDLE_REAL);
        AfterEffectRemove += AuraEffectRemoveFn(spell_retail_mounts_shape::HandleRemove, EFFECT_0, SPELL_AURA_TRANSFORM, AURA_EFFECT_HANDLE_REAL);
    }
};

// A weapon swapped, or loaded at login, while the shape is up would show again.
class retail_mounts_shape_weapons : public PlayerScript
{
public:
    retail_mounts_shape_weapons() : PlayerScript("retail_mounts_shape_weapons", { PLAYERHOOK_ON_AFTER_SET_VISIBLE_ITEM_SLOT }) { }

    void OnPlayerAfterSetVisibleItemSlot(Player* player, uint8 slot, Item* item) override
    {
        if (!item || std::find(WEAPON_SLOTS.begin(), WEAPON_SLOTS.end(), slot) == WEAPON_SLOTS.end())
            return;

        if (std::any_of(SHAPES.begin(), SHAPES.end(), [player](auto const& shape) { return player->HasAura(shape.second); }))
            HideWeapon(player, slot);
    }
};

class spell_retail_mounts_parachute : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_parachute);

    bool Validate(SpellInfo const* /*spellInfo*/) override
    {
        return ValidateSpellInfo({ SPELL_PARACHUTE });
    }

    void HandleRemove(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player || !player->IsInWorld() || !player->IsAlive() || player->IsBeingTeleported() || player->IsInFlight() || player->IsInWater())
            return;

        if (player->GetPositionZ() - player->GetFloorZ() >= PARACHUTE_HEIGHT)
            player->CastSpell(player, SPELL_PARACHUTE, true);
    }

    void Register() override
    {
        AfterEffectRemove += AuraEffectRemoveFn(spell_retail_mounts_parachute::HandleRemove, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }
};

// Player::IsInWater is what the client says (its swimming flag); Unit::IsInWater goes by the depth.
class spell_retail_mounts_water_only : public SpellScript
{
    PrepareSpellScript(spell_retail_mounts_water_only);

    SpellCastResult CheckSwimming()
    {
        Player* player = GetCaster()->ToPlayer();
        return !player || player->IsInWater() ? SPELL_CAST_OK : SPELL_FAILED_ONLY_UNDERWATER;
    }

    void Register() override
    {
        OnCheckCast += SpellCheckCastFn(spell_retail_mounts_water_only::CheckSwimming);
    }
};

class spell_retail_mounts_water_only_aura : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_water_only_aura);

    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player)
            return;

        uint32 mount = GetId();
        uint8 dry = 0;
        WatchRide(player, mount, [mount, dry](Player* rider) mutable
        {
            LiquidData const& liquid = rider->GetLiquidData();
            bool deep = (liquid.Status & MAP_LIQUID_STATUS_SWIMMING) && liquid.Level - rider->GetPositionZ() >= WADING_DEPTH;
            if (deep || rider->IsInWater())
            {
                dry = 0;
                return true;
            }

            if (++dry < DRY_CHECKS)
                return true;

            rider->RemoveAurasDueToSpell(mount);
            return false;
        });
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_water_only_aura::HandleApply, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }
};

// Registered once per speed.
class spell_retail_mounts_surface : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_surface);

public:
    explicit spell_retail_mounts_surface(int32 speed) : AuraScript(), _speed(speed) { }

private:
    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player)
            return;

        uint32 mount = GetId();
        int32 land = GetSpellInfo()->Effects[EFFECT_1].CalcValue();
        int32 surface = _speed;
        WatchRide(player, mount, [mount, land, surface](Player* rider)
        {
            // A jump keeps the speed it began with.
            if (rider->HasUnitMovementFlag(MOVEMENTFLAG_FALLING))
                return true;

            AuraEffect* speed = rider->GetAuraEffect(mount, EFFECT_1);
            if (!speed)
                return false;

            LiquidData const& liquid = rider->GetLiquidData();
            int32 wanted = liquid.Status != LIQUID_MAP_NO_WATER && rider->GetPositionZ() - liquid.Level <= SURFACE_HEIGHT ? surface : land;
            if (speed->GetAmount() != wanted)
                speed->ChangeAmount(wanted);
            return true;
        });
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_surface::HandleApply, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }

    int32 _speed;
};

class spell_retail_mounts_hivemind : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_hivemind);

    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player)
            return;

        uint32 mount = GetId();
        WatchRide(player, mount, [mount](Player* rider)
        {
            int32 passengers = 0;
            if (Vehicle const* vehicle = rider->GetVehicleKit())
                passengers = int32(std::count_if(vehicle->Seats.begin(), vehicle->Seats.end(), [](auto const& seat) { return !seat.second.IsEmpty(); }));

            // Effect 1 is the speed in the air, effect 2 the one on the ground (tools/tiers.py, FLYER_FROM_GROUND).
            for (uint8 effect : { EFFECT_1, EFFECT_2 })
                if (AuraEffect* speed = rider->GetAuraEffect(mount, effect))
                {
                    int32 wanted = speed->GetSpellInfo()->Effects[effect].CalcValue() + HIVEMIND_SPEED * passengers;
                    if (speed->GetAmount() != wanted)
                        speed->ChangeAmount(wanted);
                }

            return true;
        });
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_hivemind::HandleApply, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }
};

void AddRetailMountsScripts()
{
    RegisterSpellScript(spell_retail_mounts_scaling);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_30", SPELL_SWIM_30);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_60", SPELL_SWIM_60);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_100", SPELL_SWIM_100);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_150", SPELL_SWIM_150);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_280", SPELL_SWIM_280);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_water_walk", SPELL_WATER_WALK);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_slow_fall", SPELL_SLOW_FALL);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_shapeshift");
    RegisterSpellScript(spell_retail_mounts_shape);
    new retail_mounts_shape_weapons();
    RegisterSpellScript(spell_retail_mounts_hivemind);
    RegisterSpellScript(spell_retail_mounts_parachute);
    RegisterSpellAndAuraScriptPair(spell_retail_mounts_water_only, spell_retail_mounts_water_only_aura);
    RegisterSpellScriptWithArgs(spell_retail_mounts_surface, "spell_retail_mounts_surface_100", 100);
    RegisterSpellScriptWithArgs(spell_retail_mounts_surface, "spell_retail_mounts_surface_150", 150);
}
