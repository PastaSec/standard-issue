// Copyright Epic Games, Inc. All Rights Reserved.
// Use of this file is governed by the Unreal Engine End User License Agreement in LICENSE.txt (https://www.unrealengine.com/eula), unless a custom license from Epic governs your use.
#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "TP_FirstPersonGameMode.generated.h"

class APawn;
class AActor;

/** Template parent game mode, extended with the Standard Issue motel-shift slice. */
UCLASS(abstract)
class ATP_FirstPersonGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    ATP_FirstPersonGameMode();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;

    void Interact(APawn* Player);
    void AcceptOrder();
    FString GetStatusText() const;
    FString GetObjectiveText() const;
    FString GetCashText() const;
    float GetGrowthPercent() const;
    float GetSfxVolume() const { return SfxVolume; }
    void SetSfxVolume(float Value);
    void PlayUiSound(float Frequency = 660.0f);

private:
    enum class EStation : uint8 { Pot, Sink, DryingRack, PackingTable, Phone, Door };
    struct FStation { EStation Type; FVector Location; AActor* Visual; };

    void BuildRoom(APawn* Player);
    AActor* SpawnShape(const FVector& Location, const FVector& Scale, const FLinearColor& Color, const TCHAR* MeshPath);
    void SpawnLabel(const FVector& Location, const FString& Text);
    int32 FindNearestStation(const FVector& Location) const;
    FString PromptFor(EStation Type) const;

    TArray<FStation> Stations;
    bool bRoomBuilt = false;
    bool bPlanted = false;
    bool bWatered = false;
    bool bHarvested = false;
    bool bDried = false;
    bool bPackaged = false;
    bool bOrderAccepted = false;
    bool bDelivered = false;
    float GrowthSeconds = 0.0f;
    float SfxVolume = 0.65f;
    int32 Cash = 35;
    int32 Reputation = 0;
    FString LastStatus = TEXT("Welcome to the motel shift. Plant a crop and get an order ready.");
};
