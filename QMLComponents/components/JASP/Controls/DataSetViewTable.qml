import QtQuick
// JASP.Controls also provides a type called TableView (the analysis table), so
// use the aliased import to select Qt Quick's TableView explicitly.
import QtQuick as QQ

// Qt Quick TableView based renderer for the JASP data view.
//
// DataSetViewBase creates one instance of this item, positions it at the
// visible viewport rectangle (in content coordinates) and sizes it to the
// viewport size. The row- and column headers are frozen panes, which a plain
// Qt Quick TableView cannot express, so DataSetViewBase keeps creating and
// positioning those delegates itself (see DataSetViewBase::syncHeaderItems()).
// This item therefore only renders the cell area.
//
// The TableView's own content coordinates are aligned with the viewport: it is
// offset by the frozen header sizes, and its contentX/contentY follow the
// viewport offset so a cell lands at its content position (columnX(col),
// (row + 1) * rowHeight).
Item
{
	id:					root

	QQ.TableView
	{
		id:					cellTable

		anchors.fill:		parent
		anchors.leftMargin:	Math.min(dataSetViewController.rowNumberWidth,	parent.width)
		anchors.topMargin:	Math.min(dataSetViewController.headerHeight,	parent.height)

		clip:					true
		reuseItems:				false
		interactive:			false
		keyNavigationEnabled:	false
		pointerNavigationEnabled: false
		editTriggers:			QQ.TableView.NoEditTriggers
		selectionBehavior:		QQ.TableView.SelectionDisabled
		boundsBehavior:			Flickable.StopAtBounds

		model:					dataSetViewController.tableCellModel

		columnWidthProvider:	function(column) { return dataSetViewController.columnWidth(column) }
		rowHeightProvider:		function(row)    { return dataSetViewController.headerHeight }

		delegate: Item
		{
			id:					cellWrapper

			implicitWidth:		dataSetViewController.columnWidth(columnIndex)
			implicitHeight:		dataSetViewController.headerHeight

			// The delegate itself (DataTableViewItem) keeps its selection highlight
			// hidden, so draw it here from the model role. This way it follows
			// scrolling and selection changes without any extra C++ bookkeeping.
			Rectangle
			{
				anchors.fill:	parent
				color:			ribbonModel.dataMode && itemSelected ? jaspTheme.itemHighlight : "transparent"
			}

			Item
			{
				id:				delegateHolder
				anchors.fill:	parent

				// The inline editor is drawn by DataSetViewBase above all cells, so
				// hide this cell's own delegate while it is being edited. This is
				// declarative on purpose: it also stays correct when TableView
				// destroys/recreates the delegate while scrolling.
				visible:		!(dataSetViewController.editing
								  && dataSetViewController.editCoordinates.x === columnIndex
								  && dataSetViewController.editCoordinates.y === rowIndex)
			}

			// The old custom renderer drew these one pixel lines; the "lines" role
			// tells us which edges of a cell need one (filtered rows included).
			Rectangle { visible: (itemLines & 1) !== 0; width: 1;  color: "gray"; anchors { left:	parent.left;	top:	parent.top;	bottom:	parent.bottom } }
			Rectangle { visible: (itemLines & 2) !== 0; width: 1;  color: "gray"; anchors { right:	parent.right;	top:	parent.top;	bottom:	parent.bottom } }
			Rectangle { visible: (itemLines & 4) !== 0; height: 1; color: "gray"; anchors { top:	parent.top;	left:	parent.left;	right:	parent.right } }
			Rectangle { visible: (itemLines & 8) !== 0; height: 1; color: "gray"; anchors { bottom:	parent.bottom;	left:	parent.left;	right:	parent.right } }

			property var delegateItem: null

			function rebuild()
			{
				if(delegateItem)
				{
					dataSetViewController.destroyDelegate("cell", delegateItem)
					delegateItem = null
				}

				if(dataSetViewController.itemDelegate)
					delegateItem = dataSetViewController.createDelegate("cell", dataSetViewController.itemDelegate, delegateHolder, rowIndex, columnIndex)
			}

			Component.onCompleted: rebuild()

			// The delegate component can be assigned slightly after the view has
			// created its first items, so try again when it becomes available.
			Connections
			{
				target:		dataSetViewController
				function onItemDelegateChanged() { if(delegateItem === null) rebuild() }
			}
		}
	}

	// The TableView's viewport is driven from DataSetViewBase. Assigning (instead
	// of binding) contentX/contentY keeps working when the view clamps them to
	// the current content bounds while the model or the column widths change.
	function applyViewport()
	{
		cellTable.contentX = dataSetViewController.viewportX
		cellTable.contentY = dataSetViewController.viewportY
	}

	// Called by DataSetViewBase whenever sizes, model or viewport changed.
	function synchronize()
	{
		cellTable.forceLayout()
		applyViewport()
	}

	Component.onCompleted: applyViewport()

	Connections
	{
		target:	dataSetViewController
		function onViewportXChanged() { applyViewport() }
		function onViewportYChanged() { applyViewport() }
	}
}
