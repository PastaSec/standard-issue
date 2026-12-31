#include "StandardIssueHUDWidget.h"

#include "StandardIssueGameMode.h"
#include "TP_FirstPersonPlayerController.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/VerticalBox.h"
#include "Components/VerticalBoxSlot.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/Slider.h"
#include "Components/TextBlock.h"
#include "Blueprint/WidgetTree.h"
#include "Engine/World.h"
#include "Styling/CoreStyle.h"

UButton* UStandardIssueHUDWidget::MakeButton(const FString& Label, UVerticalBox* Parent)
{
    UButton* Button = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass());
    Button->SetBackgroundColor(FLinearColor(0.18f, 0.13f, 0.10f, 0.96f));
    UTextBlock* Text = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
    Text->SetText(FText::FromString(Label));
    Text->SetColorAndOpacity(FSlateColor(FLinearColor(0.94f, 0.86f, 0.70f)));
    Text->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 20));
    Text->SetJustification(ETextJustify::Center);
    Button->SetContent(Text);
    UVerticalBoxSlot* ButtonContentSlot = Parent->AddChildToVerticalBox(Button);
    ButtonContentSlot->SetPadding(FMargin(0.0f, 4.0f));
    ButtonContentSlot->SetSize(FSlateChildSize(ESlateSizeRule::Automatic));
    return Button;
}

void UStandardIssueHUDWidget::NativeOnInitialized()
{
    Super::NativeOnInitialized();
    if (!WidgetTree) return;
    UCanvasPanel* Root = WidgetTree->ConstructWidget<UCanvasPanel>(UCanvasPanel::StaticClass());
    WidgetTree->RootWidget = Root;

    UBorder* Card = WidgetTree->ConstructWidget<UBorder>(UBorder::StaticClass());
    Card->SetBrushColor(FLinearColor(0.055f, 0.047f, 0.042f, 0.88f));
    Card->SetPadding(FMargin(16.0f));
    UCanvasPanelSlot* CardSlot = Root->AddChildToCanvas(Card);
    CardSlot->SetPosition(FVector2D(24.0f, 24.0f));
    CardSlot->SetSize(FVector2D(430.0f, 360.0f));

    UVerticalBox* Panel = WidgetTree->ConstructWidget<UVerticalBox>(UVerticalBox::StaticClass());
    Card->SetContent(Panel);
    auto AddText = [this, Panel](const FString& Value, int32 Size, const FLinearColor& Color)
    {
        UTextBlock* Text = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
        Text->SetText(FText::FromString(Value));
        Text->SetColorAndOpacity(FSlateColor(Color));
        Text->SetFont(FCoreStyle::GetDefaultFontStyle("Regular", Size));
        Text->SetAutoWrapText(true);
        UVerticalBoxSlot* TextContentSlot = Panel->AddChildToVerticalBox(Text);
        TextContentSlot->SetPadding(FMargin(0.0f, 3.0f));
        return Text;
    };
    AddText(TEXT("STANDARD ISSUE  /  MOTEL SHIFT"), 22, FLinearColor(0.92f, 0.72f, 0.43f));
    ObjectiveText = AddText(TEXT("Loading your next objective…"), 18, FLinearColor(0.94f, 0.89f, 0.78f));
    StatusText = AddText(TEXT("Room loading…"), 16, FLinearColor(0.82f, 0.78f, 0.70f));
    CashText = AddText(TEXT("$35   |   REP 0"), 20, FLinearColor(0.61f, 0.83f, 0.57f));
    AddText(TEXT("SETTINGS  /  SFX VOLUME"), 15, FLinearColor(0.92f, 0.72f, 0.43f));
    VolumeSlider = WidgetTree->ConstructWidget<USlider>(USlider::StaticClass());
    VolumeSlider->SetValue(0.65f);
    VolumeSlider->OnValueChanged.AddDynamic(this, &UStandardIssueHUDWidget::OnVolumeChanged);
    UVerticalBoxSlot* SliderSlot = Panel->AddChildToVerticalBox(VolumeSlider);
    SliderSlot->SetPadding(FMargin(0.0f, 4.0f));
    UButton* Pause = MakeButton(TEXT("PAUSE  /  RESUME"), Panel);
    PauseButton = Pause;
    Pause->OnClicked.AddDynamic(this, &UStandardIssueHUDWidget::OnPauseClicked);

    UButton* OrderButton = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass());
    OrderButton->SetBackgroundColor(FLinearColor(0.16f, 0.23f, 0.19f, 0.96f));
    UTextBlock* OrderText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
    OrderText->SetText(FText::FromString(TEXT("PHONE ORDER")));
    OrderText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 22));
    OrderText->SetColorAndOpacity(FSlateColor(FLinearColor::White));
    OrderText->SetJustification(ETextJustify::Center);
    OrderButton->SetContent(OrderText);
    OrderButton->OnClicked.AddDynamic(this, &UStandardIssueHUDWidget::OnOrderClicked);
    UCanvasPanelSlot* OrderSlot = Root->AddChildToCanvas(OrderButton);
    OrderSlot->SetAnchors(FAnchors(1.0f, 1.0f));
    OrderSlot->SetAlignment(FVector2D(1.0f, 1.0f));
    OrderSlot->SetPosition(FVector2D(-28.0f, -132.0f));
    OrderSlot->SetSize(FVector2D(230.0f, 72.0f));

    UButton* InteractButton = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass());
    InteractButton->SetBackgroundColor(FLinearColor(0.44f, 0.27f, 0.12f, 0.98f));
    UTextBlock* InteractText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
    InteractText->SetText(FText::FromString(TEXT("INTERACT")));
    InteractText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 25));
    InteractText->SetColorAndOpacity(FSlateColor(FLinearColor::White));
    InteractText->SetJustification(ETextJustify::Center);
    InteractButton->SetContent(InteractText);
    InteractButton->OnClicked.AddDynamic(this, &UStandardIssueHUDWidget::OnInteractClicked);
    UCanvasPanelSlot* InteractSlot = Root->AddChildToCanvas(InteractButton);
    InteractSlot->SetAnchors(FAnchors(1.0f, 1.0f));
    InteractSlot->SetAlignment(FVector2D(1.0f, 1.0f));
    InteractSlot->SetPosition(FVector2D(-28.0f, -34.0f));
    InteractSlot->SetSize(FVector2D(230.0f, 82.0f));

    UButton* PauseTop = WidgetTree->ConstructWidget<UButton>(UButton::StaticClass());
    PauseTop->SetBackgroundColor(FLinearColor(0.09f, 0.08f, 0.07f, 0.9f));
    UTextBlock* PauseText = WidgetTree->ConstructWidget<UTextBlock>(UTextBlock::StaticClass());
    PauseText->SetText(FText::FromString(TEXT("Ⅱ  MENU")));
    PauseText->SetFont(FCoreStyle::GetDefaultFontStyle("Bold", 18));
    PauseText->SetColorAndOpacity(FSlateColor(FLinearColor::White));
    PauseText->SetJustification(ETextJustify::Center);
    PauseTop->SetContent(PauseText);
    PauseTop->OnClicked.AddDynamic(this, &UStandardIssueHUDWidget::OnPauseClicked);
    UCanvasPanelSlot* PauseSlot = Root->AddChildToCanvas(PauseTop);
    PauseSlot->SetAnchors(FAnchors(1.0f, 0.0f));
    PauseSlot->SetAlignment(FVector2D(1.0f, 0.0f));
    PauseSlot->SetPosition(FVector2D(-24.0f, 24.0f));
    PauseSlot->SetSize(FVector2D(150.0f, 54.0f));
}

void UStandardIssueHUDWidget::NativeTick(const FGeometry& MyGeometry, float InDeltaTime)
{
    Super::NativeTick(MyGeometry, InDeltaTime);
    if (AStandardIssueGameMode* Mode = GetWorld() ? Cast<AStandardIssueGameMode>(GetWorld()->GetAuthGameMode()) : nullptr)
    {
        if (ObjectiveText) ObjectiveText->SetText(FText::FromString(Mode->GetObjectiveText()));
        if (StatusText) StatusText->SetText(FText::FromString(Mode->GetStatusText()));
        if (CashText) CashText->SetText(FText::FromString(Mode->GetCashText()));
    }
}

void UStandardIssueHUDWidget::OnInteractClicked()
{
    if (ATP_FirstPersonPlayerController* Controller = Cast<ATP_FirstPersonPlayerController>(GetOwningPlayer())) Controller->HandleInteract();
}

void UStandardIssueHUDWidget::OnOrderClicked()
{
    if (ATP_FirstPersonPlayerController* Controller = Cast<ATP_FirstPersonPlayerController>(GetOwningPlayer())) Controller->HandleOrder();
}

void UStandardIssueHUDWidget::OnPauseClicked()
{
    if (ATP_FirstPersonPlayerController* Controller = Cast<ATP_FirstPersonPlayerController>(GetOwningPlayer())) Controller->HandlePause();
}

void UStandardIssueHUDWidget::OnVolumeChanged(float Value)
{
    if (ATP_FirstPersonPlayerController* Controller = Cast<ATP_FirstPersonPlayerController>(GetOwningPlayer())) Controller->SetSfxVolume(Value);
}
