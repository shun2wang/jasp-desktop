import QtQuick
import QtQuick.Controls
import JASP.Controls		as JaspControls
import QtQml.Models

Rectangle
{
	id:			headerRoot
	color:		(!ribbonModel.dataMode || dataTableView.view.selectionMin.x == -1
					? columnModel.chosenColumn === columnIndex && columnModel.visible 
					: (dataTableView.view.selectionMin.x <= columnIndex && dataTableView.view.selectionMax.x >= columnIndex)
				) 
				? jaspTheme.itemSelectedNoFocusColor 
				: jaspTheme.buttonColor
	
	border.width: 1
	border.color: jaspTheme.borderColor

	// Passive hover detection for the whole header, so the sort button can be
	// revealed without the mouse being captured by the areas inside the header.
	readonly	property bool	headerHovered:		headerHover.hovered

	HoverHandler
	{
		id:							headerHover
	}

	readonly	property int	__iconDim:			baseBlockDim * preferencesModel.uiScale

	function getColumnTypeIcon(type)
	{
		return String(dataSetModel.columnTypesWithIcons()[type]) === "" ? "" : jaspTheme.iconPath + dataSetModel.columnTypesWithIcons()[type]
	}


	Keys.onPressed: (event) =>
	{
		var controlPressed	= Boolean(event.modifiers & Qt.ControlModifier)

		if (controlPressed)
		{
			switch(event.key)
			{
			case Qt.Key_C:
				theView.copy(Qt.point(columnIndex, -1));
				event.accepted = true;
				break;
			case Qt.Key_X:
				theView.cut(Qt.point(columnIndex, -1));
				event.accepted = true;
				break;
			case Qt.Key_V:
				theView.paste(Qt.point(columnIndex, -1));
				event.accepted = true;
				break;
			}
		}
	}

	Image
	{
		id:						colIcon
		anchors.verticalCenter: parent.verticalCenter
		anchors.left:			parent.left
		anchors.margins:		4 * jaspTheme.uiScale


		source:					getColumnTypeIcon(columnType)
		width:					source == "" ? 0 : headerRoot.__iconDim
		height:					headerRoot.__iconDim

		sourceSize {	width:	width * 2
						height:	height * 2 }


		function setColumnType(newColumnType)
		{
			dataTableView.view.setColumnType(columnIndex, newColumnType)
		}


		MouseArea
		{
			enabled:			!virtual && computedColumnType !== computedColumnTypeAnalysis
			anchors.fill:		parent
			onClicked:
			{
				var functionCall      = function (index)
				{
					colIcon.setColumnType(columnTypesModel.getType(index));
					customMenu.hideMenus()
				}

				var props = {
					"model":		columnTypesModel,
					"functionCall": functionCall
				};

				customMenu.scrollOri.x	= dataTableView.contentX;
				customMenu.scrollOri.y	= 0;

				customMenu.toggle(headerRoot, props);

				customMenu.menuScroll.x	= Qt.binding(function() { return -1 * (dataTableView.contentX - customMenu.scrollOri.x); });
				customMenu.menuScroll.y	= 0;
				customMenu.menuMinIsMin	= true
				customMenu.sceneWidth		= Qt.binding(function() { return dataTableView.width + dataTableView.x })
			}

			hoverEnabled:		true
			preventStealing:	true
			ToolTip.visible:	containsMouse
			ToolTip.text:		qsTr("Click here to change column type")
			ToolTip.timeout:	3000
			ToolTip.delay:		500
			ToolTip.toolTip.background:		Rectangle { color: jaspTheme.tooltipBackgroundColor; radius: jaspTheme.borderRadius }
			cursorShape:		enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
		}
	}


	Text
	{
		id:							headerTextItem

		text:						headerText
		font:						jaspTheme.font
		color:						jaspTheme.textEnabled
		textFormat:					Text.Normal
		elide:						Text.ElideRight
		horizontalAlignment:		Text.AlignLeft

		anchors.left:				colIcon.right
		anchors.leftMargin:			colIcon.anchors.margins
		anchors.verticalCenter:		headerRoot.verticalCenter
		anchors.right:				colIsComputed.left
	}
	
	DataTableViewColumnHeaderComputedColumnInfo
	{
		id:						colIsComputed

		anchors.right:			sortButtons.left
		anchors.verticalCenter: parent.verticalCenter
		anchors.margins:		columnIsComputed ? 2 * jaspTheme.uiScale : 0
	}


	Image
	{
		id:						colFilterOn

		width:					columnIsFiltered ? headerRoot.__iconDim : 0
		height:					headerRoot.__iconDim

		source:					jaspTheme.iconPath + "filter.png"
		sourceSize {	width:	headerRoot.__iconDim * 2
						height:	headerRoot.__iconDim * 2 }

		anchors.right:			parent.right
		anchors.margins:		columnIsFiltered ? 2 * jaspTheme.uiScale : 0
		anchors.verticalCenter:	parent.verticalCenter
	}

	Image
	{
		id:						addIcon
		source:					jaspTheme.iconPath + "round_addition.png"
		width:					virtual && dataSetModel.columnCount() === columnIndex ? headerRoot.__iconDim : 0
		height:					headerRoot.__iconDim

		sourceSize {	width:	width * 2
						height:	height * 2 }

		anchors.centerIn:		parent
	}


	MouseArea
	{
		id:					headerMouseArea
		anchors.left:		colIcon.right
		anchors.top:		parent.top
		anchors.bottom:		parent.bottom
		anchors.right:		parent.right
		acceptedButtons:	Qt.LeftButton | Qt.RightButton
		onDoubleClicked:	(mouseEvent)=>
		{
			if(mouseEvent.button !== Qt.LeftButton)
				return;

			if (columnModel.chosenColumn === columnIndex && columnModel.visible)
				columnModel.visible = false;
			else
			{
				columnModel.chosenColumn	= columnIndex;
				columnModel.visible			= true;
			}

		}

		onClicked:	(mouseEvent)=>
		{
			if(columnIndex >= 0)
			{
				headerRoot.forceActiveFocus()

				if(mouseEvent.button === Qt.LeftButton)
				{
					dataTableView.view.select(-1, columnIndex, mouseEvent.modifiers & Qt.ShiftModifier, mouseEvent.modifiers & Qt.ControlModifier)
					columnModel.chosenColumn = columnIndex;

					if (virtual && dataSetModel.columnCount() === columnIndex)
						columnModel.visible	= true;
				}

				if(mouseEvent.button === Qt.RightButton)
				{
					ribbonModel.dataMode = true
					if(!virtual)
						dataTableView.view.select(-1, columnIndex, mouseEvent.modifiers & Qt.ShiftModifier, mouseEvent.modifiers & Qt.ControlModifier)
					dataTableView.showPopupMenu(parent, mapToGlobal(mouseEvent.x, mouseEvent.y), -1, columnIndex)
				}
			}
		}
		
		onPositionChanged:	(mouseEvent) =>
		{
			if(ribbonModel.dataMode && Boolean(mouseEvent.modifiers & Qt.ShiftModifier))
				dataTableView.view.selectHover(-1, columnIndex)

		}

		hoverEnabled:		true
		preventStealing:	true
		ToolTip.visible:	containsMouse
		ToolTip.text:		virtual ? qsTr("Add column")
								:   ("<b>" + columnTitle + "</b>"
									+ (computedColumnType === computedColumnTypeAnalysis ? "<br>" + qsTr("Computed by an analysis") + "<br>": "")
									+ (columnDescription === "" ? "" : "<br><i>" + columnDescription + "</i>")
									+ "<br><br>"
									+ (!columnModel.visible	? qsTr("Doubleclick here to change variable settings")
															: (columnModel.chosenColumn === columnIndex ? qsTr("Doubleclick here to close variable window")
																										: qsTr("Click here to change selected variable")
															  )
									  )
									+ (columnError == "" ? "" : "<br><br>" + qsTr("Computed column has error:<br>") + "<code'>" + columnError.replace("\n","<br>") + "</code>")
								  )
		cursorShape:		Qt.PointingHandCursor
	}

	// Sort control: only shown while hovering (or while this column is the
	// active sort). Cycles through unsorted -> A→Z -> Z→A -> unsorted.
	Item
	{
		id:						sortButtons
		height:					headerRoot.__iconDim
		anchors.right:			colFilterOn.left
		anchors.rightMargin:	2 * jaspTheme.uiScale
		anchors.verticalCenter:	parent.verticalCenter
		z:						20

		// Only the column that is actually sorted keeps its icon visible, the
		// other columns only show it while the mouse hovers over their header.
		readonly property bool isSortedColumn: columnName !== undefined && columnName !== "" && columnName === dataTableView.view.sortedColumnName
		readonly property int  sortPhase:      isSortedColumn ? dataTableView.view.sortState : 0

		width:					visible ? headerRoot.__iconDim : 0

		visible:	ribbonModel.dataMode && columnIndex >= 0 && !virtual
				  && (headerRoot.headerHovered || sortPhase !== 0)

		Image
		{
			anchors.fill:		parent
			visible:			parent.sortPhase === 0
			source:				jaspTheme.iconPath + "/arrow-reverse.png"
			opacity:			sortMouse.containsMouse ? 1.0 : 0.6
		}

		Image
		{
			anchors.fill:		parent
			visible:			parent.sortPhase === 1
			source:				jaspTheme.iconPath + "/sort-az.png"
			opacity:			sortMouse.containsMouse ? 1.0 : 0.85
		}

		Image
		{
			anchors.fill:		parent
			visible:			parent.sortPhase === 2
			source:				jaspTheme.iconPath + "/sort-za.png"
			opacity:			sortMouse.containsMouse ? 1.0 : 0.85
		}

		MouseArea
		{
			id:					sortMouse
			anchors.fill:		parent
			hoverEnabled:		true
			preventStealing:	true
			cursorShape:		Qt.PointingHandCursor
			ToolTip.visible:	containsMouse
			ToolTip.text:		parent.sortPhase === 0 ? qsTr("Click to sort ascending (A→Z)")
							  : parent.sortPhase === 1 ? qsTr("Sorted ascending — click to sort descending")
												 : qsTr("Sorted descending — click to clear sorting")
			ToolTip.delay:		400
			onClicked:			Qt.callLater(function() { dataTableView.view.cycleSort(columnIndex) })
		}
	}

	// Drag the right border of the header to resize the column. The width is
	// stored per column in the workspace database so it survives .jasp files.
	MouseArea
	{
		id:						resizeHandle
		width:					5 * preferencesModel.uiScale
		anchors.right:			parent.right
		anchors.top:			parent.top
		anchors.bottom:		parent.bottom
		cursorShape:			Qt.SizeHorCursor
		acceptedButtons:		Qt.LeftButton
		preventStealing:		true
		z:						30
		visible:				!virtual

		property real	_pressSceneX:	0
		property real	_pressWidth:	0
		property bool	_resized:		false

		onPressed: (mouse) =>
		{
			_pressSceneX	= mapToItem(null, mouse.x, mouse.y).x
			_pressWidth		= dataTableView.view.columnWidth(columnIndex)
			_resized		= false
		}

		onPositionChanged: (mouse) =>
		{
			if(!pressed)
				return

			var sceneX = mapToItem(null, mouse.x, mouse.y).x
			_resized = true
			dataTableView.view.previewColumnWidth(columnIndex, _pressWidth + (sceneX - _pressSceneX))
		}

		onReleased: (mouse) =>
		{
			if(_resized)
				dataTableView.view.saveColumnWidth(columnIndex, dataTableView.view.columnWidth(columnIndex))
		}
	}
}
