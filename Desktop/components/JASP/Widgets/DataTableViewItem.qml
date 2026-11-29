import QtQuick
import QtQuick.Controls
import JASP.Controls		as JaspControls
import QtQml.Models
import QtQuick.Layouts
Item
{
					id:			itemDelegateItem
	property bool	showShadow:	itemShadowText !== undefined && itemText !== undefined && itemText !== itemShadowText
	
	TextMetrics
	{
		id:		itemDelegateTextMetrics
		font:	itemDelegateText.font
		text:	itemText === undefined ? "" : itemText
		
		
		property real specialWidth:				! showShadow
												? itemDelegateItem.width 
												: Math.max(
													Math.min(itemDelegateTextMetrics.width, itemDelegateItem.width / 2), 
													itemDelegateItem.width
												)
	}
	
	TextMetrics
	{
		id:		itemDelegateLabelMetrics
		font:	itemDelegateLabel.font
		text:	itemShadowText === undefined ? "" : itemShadowText
	}

	RowLayout
	{
		anchors.fill:				parent
		spacing:					jaspTheme.itemPadding
		
		Text
		{
			id:						itemDelegateText
			text:					itemText === undefined ? "" : itemText
			textFormat:				Text.PlainText
			color:					itemActive ? jaspTheme.textEnabled : jaspTheme.textDisabled
			font:					jaspTheme.font
			verticalAlignment:		Text.AlignVCenter
			elide:					Text.ElideRight
			horizontalAlignment:	Text.AlignLeft
			height:					parent.height
			padding:				0
			Layout.maximumWidth:	! showShadow 
									? parent.width 
									: itemDelegateLabelMetrics.width > parent.width / 2
									? parent.width / 2
									: parent.width - ( itemDelegateLabelMetrics.width + 2*jaspTheme.itemPadding)
		}
			
		Text
		{
			id:						itemDelegateLabel
			text:					itemShadowText === undefined ? "" : itemShadowText
			textFormat:				Text.PlainText
			color:					jaspTheme.textDisabled
			font:					jaspTheme.font
			verticalAlignment:		Text.AlignVCenter
			horizontalAlignment:	Text.AlignRight
			elide:					Text.ElideLeft
			visible:				showShadow
			height:					parent.height
			padding:				0
			Layout.fillWidth:		true
		}
	}

	JASPMouseAreaToolTipped
	{
		z:					1234
		hoverEnabled:		true
		preventStealing:	true
		anchors.fill:		itemHighlight
		acceptedButtons:	Qt.LeftButton | Qt.RightButton
		cursorShape:		ribbonModel.dataMode ? Qt.CrossCursor : Qt.PointingHandCursor

		property int	_pressRow:		-1
		property int	_pressCol:		-1
		property bool	_dragSelecting:	false
		
		toolTipText:		(itemShadowText !== undefined && itemText !== undefined && itemText !== itemShadowText)
								? ((itemDelegateText.truncated || itemDelegateLabel.truncated) ? "%1 - %2".arg(itemText).arg(itemShadowText) : "")
								: (itemDelegateText.truncated ? itemText : "")

		onPressed:	(mouse) =>
		{
			if(!ribbonModel.dataMode || mouse.button !== Qt.LeftButton)
				return

			dataTableView.forceActiveFocus()

			_pressRow		= rowIndex
			_pressCol		= columnIndex
			_dragSelecting	= false

			// Shift/ctrl clicks keep their existing behaviour (handled on release).
			if(mouse.modifiers & (Qt.ShiftModifier | Qt.ControlModifier))
				return

			// Select immediately, but don't create the editor yet: a drag would
			// otherwise recreate the editor for every cell it passes.
			dataTableView.view.startSelection(rowIndex, columnIndex)
		}

		onPositionChanged:	(mouse) =>
		{
			if(!ribbonModel.dataMode)
				return

			if(_pressRow >= 0 && (mouse.buttons & Qt.LeftButton))
			{
				// The mouse is grabbed by the cell where the drag started, so
				// rowIndex/columnIndex stay at the anchor. Resolve the cell under
				// the cursor from scene/content coordinates instead.
				var scenePoint = mapToItem(dataTableView, mouse.x, mouse.y)
				var cell = dataTableView.view.cellAtContent(scenePoint.x + dataTableView.contentX,
													  scenePoint.y + dataTableView.contentY)

				if(cell.x >= 0 && cell.y >= 0)
				{
					// Only plain left-drags make a range selection; shift/ctrl keep
					// their click semantics.
					if(!(mouse.modifiers & (Qt.ShiftModifier | Qt.ControlModifier))
					   && (cell.y !== _pressRow || cell.x !== _pressCol))
					{
						_dragSelecting = true
						dataTableView.view.extendSelection(cell.y, cell.x)
					}
					dataTableView.view.selectHover(cell.y, cell.x)
				}
			}
			else if(mouse.modifiers & Qt.ShiftModifier)
				dataTableView.view.selectHover(rowIndex, columnIndex)
		}

		onReleased:	(mouse) =>
		{
			if(mouse.button !== Qt.LeftButton || _pressRow < 0)
				return

			if(_dragSelecting)
				dataTableView.view.endSelection()
			else
				dataTableView.view.select(_pressRow, _pressCol,
										  Boolean(mouse.modifiers & Qt.ShiftModifier),
										  Boolean(mouse.modifiers & Qt.ControlModifier))

			_pressRow		= -1
			_pressCol		= -1
			_dragSelecting	= false
		}

        onClicked:	(mouse) =>
		{
			if(ribbonModel.dataMode && mouse.button === Qt.RightButton)
			{
				dataTableView.forceActiveFocus()

				// Right-clicking inside an existing selection keeps that selection
				// (so copy/paste act on the whole area). Only a right-click outside
				// the selection moves the selection/editor to the clicked cell.
				if(dataTableView.view.isSelected(rowIndex, columnIndex))
					dataTableView.view.clearEdit()
				else
					dataTableView.view.select(rowIndex, columnIndex,
											   Boolean(mouse.modifiers & Qt.ShiftModifier),
											   Boolean(mouse.modifiers & Qt.ControlModifier))

				dataTableView.showPopupMenu(itemHighlight, mapToGlobal(mouse.x, mouse.y), rowIndex, columnIndex)
			}

			if (columnModel.visible)
				columnModel.chosenColumn = columnIndex
		}

	}

	// The visible selection highlight is drawn by the TableView delegate
	// wrapper (DataSetViewTable.qml) directly from the model role, so that it
	// follows scrolling and selection changes without any C++ bookkeeping.
	// This is only the geometry anchor for the mouse area and popup menu.
	Rectangle
	{
		id:				itemHighlight
		visible:			false
		z:					-1

		anchors
		{
			fill:			 parent
			topMargin:		-dataTableView.itemVerticalPadding
			leftMargin:		-dataTableView.itemHorizontalPadding
			rightMargin:	-dataTableView.itemHorizontalPadding
			bottomMargin:	-dataTableView.itemVerticalPadding
		}
	}

}

