#include "StandardIssueGameMode.h"

#include "GameFramework/Character.h"
#include "GameFramework/PlayerController.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/StaticMesh.h"
#include "Engine/TextRenderActor.h"
#include "Components/StaticMeshComponent.h"
#include "Components/TextRenderComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Sound/SoundWaveProcedural.h"
#include "Kismet/GameplayStatics.h"
#include "UObject/ConstructorHelpers.h"

void ATP_FirstPersonGameMode::BeginPlay()
{
    Super::BeginPlay();
    if (APawn* Player = UGameplayStatics::GetPlayerPawn(this, 0)) BuildRoom(Player);
}

void ATP_FirstPersonGameMode::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    if (!bRoomBuilt)
        if (APawn* Player = UGameplayStatics::GetPlayerPawn(this, 0)) BuildRoom(Player);
    if (bPlanted && bWatered && !bHarvested) GrowthSeconds = FMath::Min(24.0f, GrowthSeconds + DeltaSeconds);
}

AActor* ATP_FirstPersonGameMode::SpawnShape(const FVector& Location, const FVector& Scale, const FLinearColor& Color, const TCHAR* MeshPath)
{
    if (!GetWorld()) return nullptr;
    UStaticMesh* Mesh = LoadObject<UStaticMesh>(nullptr, MeshPath);
    if (!Mesh) return nullptr;
    AStaticMeshActor* Shape = GetWorld()->SpawnActor<AStaticMeshActor>(Location, FRotator::ZeroRotator);
    if (!Shape) return nullptr;
    UStaticMeshComponent* Component = Shape->GetStaticMeshComponent();
    Component->SetStaticMesh(Mesh);
    Component->SetWorldScale3D(Scale);
    Component->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
    Component->SetCollisionProfileName(TEXT("BlockAll"));
    for (int32 Index = 0; Index < Component->GetNumMaterials(); ++Index)
    {
        if (UMaterialInterface* Base = Component->GetMaterial(Index))
        {
            UMaterialInstanceDynamic* Dynamic = UMaterialInstanceDynamic::Create(Base, Shape);
            Dynamic->SetVectorParameterValue(TEXT("Color"), Color);
            Dynamic->SetVectorParameterValue(TEXT("BaseColor"), Color);
            Component->SetMaterial(Index, Dynamic);
        }
    }
    return Shape;
}

void ATP_FirstPersonGameMode::SpawnLabel(const FVector& Location, const FString& Text)
{
    if (ATextRenderActor* Label = GetWorld()->SpawnActor<ATextRenderActor>(Location, FRotator(0.0f, 180.0f, 90.0f)))
    {
        Label->GetTextRender()->SetText(FText::FromString(Text));
        Label->GetTextRender()->SetWorldSize(26.0f);
        Label->GetTextRender()->SetTextRenderColor(FColor(238, 222, 193));
        Label->GetTextRender()->SetHorizontalAlignment(EHorizTextAligment::EHTA_Center);
    }
}

void ATP_FirstPersonGameMode::BuildRoom(APawn* Player)
{
    if (bRoomBuilt || !Player) return;
    bRoomBuilt = true;
    const FVector Forward = Player->GetActorForwardVector().GetSafeNormal2D();
    const FVector Right = Player->GetActorRightVector().GetSafeNormal2D();
    const FVector Center = Player->GetActorLocation() + Forward * 80.0f;
    const FVector Floor = Center - FVector(0, 0, 100);
    const TCHAR* Cube = TEXT("/Engine/BasicShapes/Cube.Cube");
    const TCHAR* Cylinder = TEXT("/Engine/BasicShapes/Cylinder.Cylinder");
    SpawnShape(Floor, FVector(6.2f, 5.2f, 0.16f), FLinearColor(0.22f, 0.19f, 0.17f), Cube);
    SpawnShape(Center + FVector(0, 0, 135) - Forward * 520, FVector(6.2f, 0.12f, 2.4f), FLinearColor(0.32f, 0.25f, 0.21f), Cube);
    SpawnShape(Center + FVector(0, 0, 135) + Forward * 520, FVector(6.2f, 0.12f, 2.4f), FLinearColor(0.32f, 0.25f, 0.21f), Cube);
    SpawnShape(Center + Right * 620 + FVector(0, 0, 135), FVector(0.12f, 5.2f, 2.4f), FLinearColor(0.32f, 0.25f, 0.21f), Cube);
    SpawnShape(Center - Right * 620 + FVector(0, 0, 135), FVector(0.12f, 5.2f, 2.4f), FLinearColor(0.32f, 0.25f, 0.21f), Cube);

    auto Place = [this, &Center, &Forward, &Right, Cube](EStation Kind, const FVector& Offset, const FVector& Scale, const FLinearColor& Color, const TCHAR* Mesh, const FString& Label)
    {
        const FVector Position = Center + Forward * Offset.X + Right * Offset.Y + FVector(0, 0, Offset.Z);
        AActor* Visual = SpawnShape(Position, Scale, Color, Mesh);
        SpawnLabel(Position + FVector(0, 0, 105), Label);
        Stations.Add({Kind, Position, Visual});
    };
    Place(EStation::Pot, FVector(250, -300, 0), FVector(0.42f, 0.42f, 0.38f), FLinearColor(0.19f, 0.30f, 0.20f), Cylinder, TEXT("GROW"));
    Place(EStation::Sink, FVector(330, -70, 0), FVector(0.75f, 0.50f, 0.48f), FLinearColor(0.30f, 0.34f, 0.36f), Cube, TEXT("WATER"));
    Place(EStation::DryingRack, FVector(250, 170, 0), FVector(0.85f, 0.32f, 0.58f), FLinearColor(0.42f, 0.31f, 0.19f), Cube, TEXT("DRY"));
    Place(EStation::PackingTable, FVector(-20, 340, 0), FVector(0.90f, 0.48f, 0.42f), FLinearColor(0.38f, 0.25f, 0.16f), Cube, TEXT("PACK"));
    Place(EStation::Phone, FVector(-250, 250, 0), FVector(0.35f, 0.30f, 0.34f), FLinearColor(0.10f, 0.11f, 0.13f), Cube, TEXT("PHONE"));
    Place(EStation::Door, FVector(-430, -330, 10), FVector(0.12f, 0.62f, 1.05f), FLinearColor(0.42f, 0.24f, 0.13f), Cube, TEXT("DELIVER"));
    SpawnShape(Center + Forward * -260 + Right * 360, FVector(1.0f, 0.65f, 0.38f), FLinearColor(0.42f, 0.27f, 0.21f), Cube);
    SpawnShape(Center + Forward * -340 + Right * 360 + FVector(0, 0, 55), FVector(0.82f, 0.53f, 0.15f), FLinearColor(0.57f, 0.49f, 0.38f), Cube);
    LastStatus = TEXT("Room ready. Walk to the phone, pot, and workstations; tap INTERACT nearby.");
}

int32 ATP_FirstPersonGameMode::FindNearestStation(const FVector& Location) const
{
    int32 Best = INDEX_NONE;
    float BestDistance = 360.0f;
    for (int32 Index = 0; Index < Stations.Num(); ++Index)
    {
        const float Distance = FVector::Dist2D(Location, Stations[Index].Location);
        if (Distance < BestDistance) { BestDistance = Distance; Best = Index; }
    }
    return Best;
}

FString ATP_FirstPersonGameMode::PromptFor(EStation Type) const
{
    switch (Type)
    {
        case EStation::Pot: return bHarvested ? TEXT("Pot: crop cleared. Start the next batch") : (!bPlanted ? TEXT("Pot: plant seed") : (!bWatered ? TEXT("Pot: water at the sink") : (GrowthSeconds >= 24.0f ? TEXT("Pot: harvest the mature crop") : FString::Printf(TEXT("Growing: %d%%"), FMath::RoundToInt(GetGrowthPercent())))));
        case EStation::Sink: return bPlanted && !bWatered ? TEXT("Sink: water the planted crop") : TEXT("Sink: no water needed right now");
        case EStation::DryingRack: return bHarvested && !bDried ? TEXT("Rack: dry the harvested crop") : TEXT("Rack: waiting for harvested crop");
        case EStation::PackingTable: return bDried && !bPackaged ? TEXT("Table: package the dried crop") : TEXT("Table: waiting for dried crop");
        case EStation::Phone: return bOrderAccepted ? TEXT("Phone: order accepted") : TEXT("Phone: accept the motel order");
        case EStation::Door: return bPackaged && bOrderAccepted && !bDelivered ? TEXT("Door: deliver the order") : TEXT("Door: delivery needs an order and package");
    }
    return TEXT("Interact");
}

void ATP_FirstPersonGameMode::Interact(APawn* Player)
{
    if (!Player) return;
    const int32 Index = FindNearestStation(Player->GetActorLocation());
    if (Index == INDEX_NONE) { LastStatus = TEXT("Move closer to a workstation to use it."); return; }
    switch (Stations[Index].Type)
    {
        case EStation::Pot:
            if (!bPlanted) { bPlanted = true; LastStatus = TEXT("Seed planted. Water it at the sink to start growth."); PlayUiSound(590); }
            else if (bHarvested) { bPlanted = true; bWatered = false; bHarvested = false; bDried = false; bPackaged = false; GrowthSeconds = 0; LastStatus = TEXT("Fresh seed planted. Water it to begin the next batch."); PlayUiSound(590); }
            else if (GrowthSeconds < 24.0f) LastStatus = FString::Printf(TEXT("Crop is growing: %d%%"), FMath::RoundToInt(GetGrowthPercent()));
            else if (!bHarvested) { bHarvested = true; LastStatus = TEXT("Mature crop harvested. Take it to the drying rack."); PlayUiSound(820); }
            break;
        case EStation::Sink:
            if (bPlanted && !bWatered) { bWatered = true; LastStatus = TEXT("Crop watered. Growth started; check back in about 24 seconds."); PlayUiSound(520); }
            else LastStatus = TEXT("The sink is ready, but no crop needs water.");
            break;
        case EStation::DryingRack:
            if (bHarvested && !bDried) { bDried = true; LastStatus = TEXT("Crop dried. Take it to the packing table."); PlayUiSound(720); }
            else LastStatus = TEXT("Nothing is ready to dry yet.");
            break;
        case EStation::PackingTable:
            if (bDried && !bPackaged) { bPackaged = true; LastStatus = TEXT("Package sealed. Accept the phone order, then deliver at the door."); PlayUiSound(880); }
            else LastStatus = TEXT("Dry the crop before packaging it.");
            break;
        case EStation::Phone: AcceptOrder(); break;
        case EStation::Door:
            if (bPackaged && bOrderAccepted && !bDelivered) { bDelivered = true; Cash += 80; ++Reputation; LastStatus = TEXT("Order delivered! +$80 and +1 reputation. Nice work."); PlayUiSound(990); }
            else LastStatus = TEXT("Accept the order and prepare a package before delivery.");
            break;
    }
}

void ATP_FirstPersonGameMode::AcceptOrder()
{
	if (bDelivered)
	{
		bDelivered = false;
		bPlanted = false;
		bWatered = false;
		bHarvested = false;
		bDried = false;
		bPackaged = false;
		GrowthSeconds = 0.0f;
	}
	bOrderAccepted = true;
	LastStatus = TEXT("Order accepted: prepare one package and deliver it at the door for $80.");
    PlayUiSound(740);
}

FString ATP_FirstPersonGameMode::GetStatusText() const
{
    if (APawn* Player = UGameplayStatics::GetPlayerPawn(this, 0))
    {
        const int32 Index = FindNearestStation(Player->GetActorLocation());
        if (Index != INDEX_NONE) return LastStatus + TEXT("\n\n") + PromptFor(Stations[Index].Type);
    }
    return LastStatus;
}

FString ATP_FirstPersonGameMode::GetObjectiveText() const
{
    if (!bOrderAccepted) return TEXT("Next: check the phone for today's order.");
    if (!bPlanted) return TEXT("Next: plant a seed in the pot.");
    if (!bWatered) return TEXT("Next: water the crop at the sink.");
    if (GrowthSeconds < 24.0f && !bHarvested) return FString::Printf(TEXT("Next: let it grow (%d%%)."), FMath::RoundToInt(GetGrowthPercent()));
    if (!bHarvested) return TEXT("Next: harvest the mature crop.");
    if (!bDried) return TEXT("Next: dry the crop on the rack.");
    if (!bPackaged) return TEXT("Next: package it at the table.");
    if (!bDelivered) return TEXT("Next: deliver the order at the door.");
    return TEXT("Order complete! Grow another batch or accept another order.");
}

FString ATP_FirstPersonGameMode::GetCashText() const
{
    return FString::Printf(TEXT("$%d   |   REP %d"), Cash, Reputation);
}

float ATP_FirstPersonGameMode::GetGrowthPercent() const
{
    return bWatered ? FMath::Clamp(GrowthSeconds / 24.0f * 100.0f, 0.0f, 100.0f) : 0.0f;
}

void ATP_FirstPersonGameMode::SetSfxVolume(float Value)
{
    SfxVolume = FMath::Clamp(Value, 0.0f, 1.0f);
}

void ATP_FirstPersonGameMode::PlayUiSound(float Frequency)
{
    if (SfxVolume <= 0.001f || !GetWorld()) return;
    constexpr int32 SampleRate = 22050;
    constexpr int32 SampleCount = 3307;
    USoundWaveProcedural* Wave = NewObject<USoundWaveProcedural>(this);
    Wave->SetSampleRate(SampleRate);
    Wave->NumChannels = 1;
    Wave->Duration = static_cast<float>(SampleCount) / SampleRate;
    Wave->bLooping = false;
    TArray<int16> Samples;
    Samples.SetNumUninitialized(SampleCount);
    for (int32 Index = 0; Index < SampleCount; ++Index)
    {
        const float Time = static_cast<float>(Index) / SampleRate;
        const float Envelope = FMath::Min(1.0f, static_cast<float>(Index) / 120.0f) * FMath::Exp(-Time * 8.0f);
        const float Signal = FMath::Sin(2.0f * PI * Frequency * Time) * Envelope * 5000.0f;
        Samples[Index] = static_cast<int16>(Signal);
    }
    Wave->QueueAudio(reinterpret_cast<const uint8*>(Samples.GetData()), Samples.Num() * sizeof(int16));
    UGameplayStatics::PlaySound2D(this, Wave, SfxVolume);
}
