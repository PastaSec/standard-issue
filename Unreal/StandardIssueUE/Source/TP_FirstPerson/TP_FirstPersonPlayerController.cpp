// Copyright Epic Games, Inc. All Rights Reserved.
// Use of this file is governed by the Unreal Engine End User License Agreement in LICENSE.txt (https://www.unrealengine.com/eula), unless a custom license from Epic governs your use.


#include "TP_FirstPersonPlayerController.h"
#include "EnhancedInputSubsystems.h"
#include "Engine/LocalPlayer.h"
#include "InputMappingContext.h"
#include "TP_FirstPersonCameraManager.h"
#include "Blueprint/UserWidget.h"
#include "TP_FirstPerson.h"
#include "Widgets/Input/SVirtualJoystick.h"
#include "StandardIssueHUDWidget.h"
#include "StandardIssueGameMode.h"
#include "Kismet/GameplayStatics.h"
#include "InputCoreTypes.h"

ATP_FirstPersonPlayerController::ATP_FirstPersonPlayerController()
{
	// set the player camera manager class
	PlayerCameraManagerClass = ATP_FirstPersonCameraManager::StaticClass();
}

void ATP_FirstPersonPlayerController::BeginPlay()
{
	Super::BeginPlay();

	
	// only spawn touch controls on local player controllers
	if (IsLocalPlayerController() && ShouldUseTouchControls())
	{
		// spawn the mobile controls widget
		MobileControlsWidget = CreateWidget<UUserWidget>(this, MobileControlsWidgetClass);

		if (MobileControlsWidget)
		{
			// add the controls to the player screen
			MobileControlsWidget->AddToPlayerScreen(0);

		} else {

			UE_LOG(LogTP_FirstPerson, Error, TEXT("Could not spawn mobile controls widget."));

		}

	}

	if (IsLocalPlayerController())
	{
		StandardIssueHUD = CreateWidget<UStandardIssueHUDWidget>(this, UStandardIssueHUDWidget::StaticClass());
		if (StandardIssueHUD) StandardIssueHUD->AddToViewport(10);
		bShowMouseCursor = !ShouldUseTouchControls();
		bEnableClickEvents = true;
		bEnableTouchEvents = true;
		SetInputMode(FInputModeGameAndUI());
	}
}

void ATP_FirstPersonPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
	if (InputComponent)
	{
		InputComponent->BindKey(EKeys::E, IE_Pressed, this, &ATP_FirstPersonPlayerController::HandleInteract);
		InputComponent->BindKey(EKeys::Q, IE_Pressed, this, &ATP_FirstPersonPlayerController::HandleOrder);
		InputComponent->BindKey(EKeys::Escape, IE_Pressed, this, &ATP_FirstPersonPlayerController::HandlePause);
	}

	// only add IMCs for local player controllers
	if (IsLocalPlayerController())
	{
		// Add Input Mapping Context
		if (UEnhancedInputLocalPlayerSubsystem* Subsystem = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(GetLocalPlayer()))
		{
			for (UInputMappingContext* CurrentContext : DefaultMappingContexts)
			{
				Subsystem->AddMappingContext(CurrentContext, 0);
			}

			// only add these IMCs if we're not using mobile touch input
			if (!ShouldUseTouchControls())
			{
				for (UInputMappingContext* CurrentContext : MobileExcludedMappingContexts)
				{
					Subsystem->AddMappingContext(CurrentContext, 0);
				}
			}
		}
	}
	
}

bool ATP_FirstPersonPlayerController::ShouldUseTouchControls() const
{
	// are we on a mobile platform? Should we force touch?
	return SVirtualJoystick::ShouldDisplayTouchInterface() || bForceTouchControls;
}

void ATP_FirstPersonPlayerController::HandleInteract()
{
	if (AStandardIssueGameMode* Mode = Cast<AStandardIssueGameMode>(GetWorld()->GetAuthGameMode())) Mode->Interact(GetPawn());
}

void ATP_FirstPersonPlayerController::HandleOrder()
{
	if (AStandardIssueGameMode* Mode = Cast<AStandardIssueGameMode>(GetWorld()->GetAuthGameMode())) Mode->AcceptOrder();
}

void ATP_FirstPersonPlayerController::HandlePause()
{
	if (GetWorld()) UGameplayStatics::SetGamePaused(this, !UGameplayStatics::IsGamePaused(this));
}

void ATP_FirstPersonPlayerController::SetSfxVolume(float Value)
{
	if (AStandardIssueGameMode* Mode = Cast<AStandardIssueGameMode>(GetWorld()->GetAuthGameMode())) Mode->SetSfxVolume(Value);
}
