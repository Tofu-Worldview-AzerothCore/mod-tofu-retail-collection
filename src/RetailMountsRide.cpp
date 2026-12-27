/*
 * Tofu Worldview: how the collection's mounts ride, beyond the speeds in their summon spells (tools/tiers.py, data/traits.tsv, data/scaling.tsv).
 *
 * A summon spell has three effects and the mounted aura takes one, so everything else a mount can do comes from the scripts below, each named on the spell in spell_script_names:
 * - spell_retail_mounts_scaling: +60% on the ground below Journeyman Riding (150), like a stock apprentice mount.
 * - spell_retail_mounts_swim_<n>, _water_walk, _slow_fall: while the mount is up the rider also has a hidden server-only aura (900091 to 900096, data/sql/db-world/mod_retail_collection_traits.sql). The client learns of its effect from the core's own speed, water walk, and feather fall packets, and shows no buff.
 * - spell_retail_mounts_parachute: getting off in the air opens the stock parachute (45472, the one the core uses over Dalaran).
 *
 * A mount has one ground speed, the same everywhere (Chris, 2026-12-27).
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

    constexpr uint32 SPELL_PARACHUTE = 45472;
    constexpr float PARACHUTE_HEIGHT = 8.0f;  // yards above the ground from which getting off opens it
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

// One hidden aura on the rider for as long as the mount is up; registered once per aura.
class spell_retail_mounts_helper : public AuraScript
{
    PrepareAuraScript(spell_retail_mounts_helper);

public:
    explicit spell_retail_mounts_helper(uint32 helper) : AuraScript(), _helper(helper) { }

private:
    bool Validate(SpellInfo const* /*spellInfo*/) override
    {
        return ValidateSpellInfo({ _helper });
    }

    void HandleApply(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        Player* player = GetTarget()->ToPlayer();
        if (!player)
            return;

        if (player->IsInWorld())
        {
            player->AddAura(_helper, player);
            return;
        }

        // A mount saved at logout is loaded before the player is in the world: add the aura on the first update there. The queue is destroyed with the player.
        uint32 helper = _helper;
        uint32 mount = GetId();
        player->m_Events.AddEventAtOffset([player, helper, mount]()
        {
            if (player->HasAura(mount))
                player->AddAura(helper, player);
        }, 1ms);
    }

    void HandleRemove(AuraEffect const* /*aurEff*/, AuraEffectHandleModes /*mode*/)
    {
        GetTarget()->RemoveAurasDueToSpell(_helper);
    }

    void Register() override
    {
        AfterEffectApply += AuraEffectApplyFn(spell_retail_mounts_helper::HandleApply, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
        AfterEffectRemove += AuraEffectRemoveFn(spell_retail_mounts_helper::HandleRemove, EFFECT_0, SPELL_AURA_MOUNTED, AURA_EFFECT_HANDLE_REAL);
    }

    uint32 _helper;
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

void AddRetailMountsScripts()
{
    RegisterSpellScript(spell_retail_mounts_scaling);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_30", SPELL_SWIM_30);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_100", SPELL_SWIM_100);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_150", SPELL_SWIM_150);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_swim_280", SPELL_SWIM_280);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_water_walk", SPELL_WATER_WALK);
    RegisterSpellScriptWithArgs(spell_retail_mounts_helper, "spell_retail_mounts_slow_fall", SPELL_SLOW_FALL);
    RegisterSpellScript(spell_retail_mounts_parachute);
}
