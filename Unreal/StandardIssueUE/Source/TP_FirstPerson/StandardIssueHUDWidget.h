#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "StandardIssueHUDWidget.generated.h"

class UCanvasPanel;
class UTextBlock;
class UButton;
class USlider;
class UVerticalBox;

UCLASS()
class TP_FIRSTPERSON_API UStandardIssueHUDWidget : public UUserWidget
{
    GENERATED_BODY()
protected:
    virtual void NativeOnInitialized() override;
    virtual void NativeTick(const FGeometry& MyGeometry, float InDeltaTime) override;
private:
    UFUNCTION() void OnInteractClicked();
    UFUNCTION() void OnOrderClicked();
    UFUNCTION() void OnPauseClicked();
    UFUNCTION() void OnVolumeChanged(float Value);
    UButton* MakeButton(const FString& Label, UVerticalBox* Parent);

    UPROPERTY() TObjectPtr<UTextBlock> StatusText;
    UPROPERTY() TObjectPtr<UTextBlock> ObjectiveText;
    UPROPERTY() TObjectPtr<UTextBlock> CashText;
    UPROPERTY() TObjectPtr<UButton> PauseButton;
    UPROPERTY() TObjectPtr<USlider> VolumeSlider;
};
